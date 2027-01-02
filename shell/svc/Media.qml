pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// what plays now, in the browser or anywhere else
Singleton {
    id: root
    readonly property var players: Mpris.players.values
    property var last: null // stays when it is paused
    readonly property var player: players.find(p => p.isPlaying) ?? (players.includes(last) ? last : players[0]) ?? null
    onPlayerChanged: if (player?.isPlaying) last = player
    readonly property var song: player?.trackTitle ? {
        title: player.trackTitle, artist: player.trackArtist ?? "", art: player.trackArtUrl ?? "",
        playing: player.isPlaying, next: player.canGoNext, previous: player.canGoPrevious
    } : null

    function press(what) {
        if (!player) return;
        if (what === "toggle" && player.canTogglePlaying) player.togglePlaying();
        if (what === "next" && player.canGoNext) player.next();
        if (what === "previous" && player.canGoPrevious) player.previous();
    }
}
