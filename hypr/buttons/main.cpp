// hyprland tells every app that it fills the screen and that it can't be minimized, so the square
// button never changes and minimize does nothing. this tells them the truth, windows.lua decides it:
//   hl.plugin.buttons.full(address, true or false)
// and pressing minimize reaches windows.lua as the "window.minimize" event
#include <algorithm>
#include <any>
#include <cmath>
#include <cstring>
#include <dlfcn.h>
#include <sstream>
#include <unordered_map>
#include <vector>

#define private public // the toplevels and their wayland resource have no other way in
#include <hyprland/src/protocols/XDGShell.hpp>
#include <hyprland/src/render/ElementRenderer.hpp>
#include <hyprland/src/desktop/view/Popup.hpp>
#undef private
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/pass/SurfacePassElement.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/view/surfaceTree/PopupOwner.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/plugins/PluginAPI.hpp>

extern "C" { // hyprland brings lua itself
const char* lua_tolstring(lua_State*, int, size_t*);
int         lua_toboolean(lua_State*, int);
}

static std::vector<CHyprSignalListener>                            always;
static std::unordered_map<CXDGToplevelResource*, std::vector<CHyprSignalListener>> listening;

static SP<CXDGToplevelResource> toplevelOf(const Desktop::View::CWindow* window) {
    for (const auto& t : PROTO::xdgShell->m_toplevels) {
        if (t && t->m_window.get() == window)
            return t;
    }
    return nullptr;
}

static void listen(PHLWINDOW window) {
    const auto toplevel = window ? toplevelOf(window.get()) : nullptr;
    if (!toplevel || listening.contains(toplevel.get()))
        return;

    if (toplevel->m_resource->version() >= 5) {
        wl_array can;
        wl_array_init(&can);
        for (const uint32_t c : {XDG_TOPLEVEL_WM_CAPABILITIES_FULLSCREEN, XDG_TOPLEVEL_WM_CAPABILITIES_MAXIMIZE, XDG_TOPLEVEL_WM_CAPABILITIES_MINIMIZE})
            *static_cast<uint32_t*>(wl_array_add(&can, sizeof(uint32_t))) = c;
        toplevel->m_resource->sendWmCapabilities(&can);
        wl_array_release(&can);
        if (toplevel->m_owner)
            toplevel->m_owner->scheduleConfigure();
    }

    auto* const key = toplevel.get();
    auto&       on  = listening[key];
    on.push_back(toplevel->m_events.stateChanged.listen([key] {
        if (key->m_state.requestsMinimize.value_or(false) && key->m_window)
            Event::bus()->m_events.window.minimize.emit(key->m_window.lock(), true);
    }));
    on.push_back(toplevel->m_events.destroy.listen([key] { listening.erase(key); }));
}

// an app that doesn't fill the screen keeps a see-through strip around itself for its shadow. hyprland
// draws that strip as if it were the window, so this moves the picture over by as much
using Draw = void (*)(Render::IElementRenderer*, Render::CRenderContext&, PHLWINDOW, SP<CWLSurfaceResource>, PHLMONITOR, bool, const Vector2D&, const Vector2D&, bool);
static CFunctionHook* crop = nullptr;

static void cropped(Render::IElementRenderer* self, Render::CRenderContext& ctx, PHLWINDOW window, SP<CWLSurfaceResource> surface, PHLMONITOR monitor, bool main,
                    const Vector2D& size, const Vector2D& unscaled, bool misaligned) {
    reinterpret_cast<Draw>(crop->m_original)(self, ctx, window, surface, monitor, main, size, unscaled, misaligned);
    if (!main || !window || !surface || window->backend().isX11())
        return;
    const auto strip = window->backend().geometry().box;
    const auto whole = surface->m_current.size;
    if ((strip.x <= 0 && strip.y <= 0) || strip.w <= 0 || strip.h <= 0 || whole.x <= 0 || whole.y <= 0)
        return;

    auto&      from = ctx.m_data.primarySurfaceUVTopLeft;
    auto&      to   = ctx.m_data.primarySurfaceUVBottomRight;
    const bool all  = from == Vector2D(-1, -1);
    const auto move = strip.pos() / whole;
    const auto end  = (strip.pos() + strip.size()) / whole;
    to              = (all ? Vector2D(1, 1) : to) + move;
    to              = Vector2D(std::min(to.x, end.x), std::min(to.y, end.y));
    from            = (all ? Vector2D() : from) + move;
}

// firefox draws into a second surface on top of its window, that one moves over the same way
using Piece = void (*)(CSurfacePassElement*, const CSurfacePassElement::SRenderData&);
static CFunctionHook* piece = nullptr;

static void pieced(CSurfacePassElement* self, const CSurfacePassElement::SRenderData& data) {
    reinterpret_cast<Piece>(piece->m_original)(self, data);
    if (!data.mainSurface && !data.popup && data.pWindow && !data.pWindow->backend().isX11())
        self->m_data.localPos -= data.pWindow->backend().geometry().box.pos();
}

static Vector2D stripOf(const Desktop::View::CWindow* window) {
    return window && !window->backend().isX11() ? window->backend().geometry().box.pos() : Vector2D();
}

// the mouse has to land where the picture is now, on the window
using Hit = SP<CWLSurfaceResource> (*)(const Desktop::CViewHitTester*, const Vector2D&, PHLWINDOW, Vector2D&);
static CFunctionHook* hit = nullptr;

static SP<CWLSurfaceResource> hitting(const Desktop::CViewHitTester* self, const Vector2D& pos, PHLWINDOW window, Vector2D& local) {
    return reinterpret_cast<Hit>(hit->m_original)(self, pos + stripOf(window.get()), window, local);
}

// and on its menus
using HitMenu = bool (*)(const Desktop::View::CPopupOwner*, const Vector2D&);
static CFunctionHook* hitMenu = nullptr;

static bool hittingMenu(const Desktop::View::CPopupOwner* self, const Vector2D& pos) {
    const auto head   = self->popupHead();
    const auto window = head ? head->m_windowOwner.lock() : nullptr;
    return reinterpret_cast<HitMenu>(hitMenu->m_original)(self, pos + stripOf(window.get()));
}

// what has to be drawn again moved up and left too, so this takes that much more
using Redraw = void (*)(Monitor::CMonitor*, const pixman_region32_t*);
using RedrawBox = void (*)(Monitor::CMonitor*, const CBox&);
static CFunctionHook* redraw    = nullptr;
static CFunctionHook* redrawBox = nullptr;

static Vector2D widest(const Monitor::CMonitor* monitor) {
    Vector2D most;
    for (const auto& t : PROTO::xdgShell->m_toplevels) {
        const auto window = t ? t->m_window.lock() : nullptr;
        const auto strip  = stripOf(window.get());
        most              = {std::max(most.x, strip.x), std::max(most.y, strip.y)};
    }
    return {std::ceil(most.x * monitor->m_scale), std::ceil(most.y * monitor->m_scale)};
}

static void redrawing(Monitor::CMonitor* self, const pixman_region32_t* region) {
    reinterpret_cast<Redraw>(redraw->m_original)(self, region);
    const auto more = widest(self);
    if (more == Vector2D())
        return;
    CRegion moved(region);
    moved.translate(-more);
    reinterpret_cast<Redraw>(redraw->m_original)(self, moved.pixman());
}

static void redrawingBox(Monitor::CMonitor* self, const CBox& box) {
    const auto more = widest(self);
    reinterpret_cast<RedrawBox>(redrawBox->m_original)(self, CBox{box.pos() - more, box.size() + more});
}

static int full(lua_State* L) {
    const char* address = lua_tolstring(L, 1, nullptr);
    const bool  is      = lua_toboolean(L, 2);
    if (!address || !crop)
        return 0;
    const auto window = reinterpret_cast<const Desktop::View::CWindow*>(std::strtoull(address, nullptr, 16));
    if (const auto toplevel = toplevelOf(window)) // only compared, never read through
        toplevel->setMaximized(is);
    return 0;
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    if (std::strcmp(__hyprland_api_get_hash(), __hyprland_api_get_client_hash()) != 0)
        throw std::runtime_error("made for another hyprland, run `rice`");

#pragma GCC diagnostic ignored "-Wpmf-conversions"
    const auto change = [handle](CFunctionHook*& hook, void* from, void* to) {
        hook = from ? HyprlandAPI::createFunctionHook(handle, from, to) : nullptr;
        if (!hook || !hook->hook())
            throw std::runtime_error("this hyprland can't be changed that way");
    };
    change(crop, reinterpret_cast<void*>(&Render::IElementRenderer::calculateUVForSurface), reinterpret_cast<void*>(&cropped));
    change(piece, dlsym(RTLD_DEFAULT, "_ZN19CSurfacePassElementC1ERKNS_11SRenderDataE"), reinterpret_cast<void*>(&pieced));
    change(hit, reinterpret_cast<void*>(&Desktop::CViewHitTester::windowSurfaceAt), reinterpret_cast<void*>(&hitting));
    change(hitMenu, reinterpret_cast<void*>(&Desktop::View::CPopupOwner::hasPopupAt), reinterpret_cast<void*>(&hittingMenu));
    change(redraw, reinterpret_cast<void*>(static_cast<void (Monitor::CMonitor::*)(const pixman_region32_t*)>(&Monitor::CMonitor::addDamage)), reinterpret_cast<void*>(&redrawing));
    change(redrawBox, reinterpret_cast<void*>(static_cast<void (Monitor::CMonitor::*)(const CBox&)>(&Monitor::CMonitor::addDamage)), reinterpret_cast<void*>(&redrawingBox));

    HyprlandAPI::addLuaFunction(handle, "buttons", "full", full);
    always.push_back(Event::bus()->m_events.window.openEarly.listen([](PHLWINDOW w) { listen(w); }));
    for (const auto& t : PROTO::xdgShell->m_toplevels) {
        if (t && t->m_window)
            listen(t->m_window.lock());
    }
    return {"buttons", "window buttons that say what the window does", "daniel", "1"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    listening.clear();
    always.clear();
}
