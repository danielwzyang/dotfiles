-- asks two plain http pages that have a fixed answer. a wifi that wants a sign-in
-- answers with its own page instead, so if neither answer is right, show the button
local CHECK = [[
nmcli -t -f TYPE,STATE device | grep -q '^wifi:connected' || { echo off; exit; }
for try in 'success http://detectportal.firefox.com/success.txt' 'Microsoft http://www.msftconnecttest.com/connecttest.txt'; do
  curl -s -m 5 "${try#* }" | grep -q "^${try%% *}" && { echo online; exit; }
done
echo signin
]]

local misses = 0

barWidget.setVisible(false)
barWidget.setGlyph("login")
barWidget.setText("Sign in")
barWidget.setGlyphColor("tertiary")
barWidget.setColor("tertiary")
noctalia.setUpdateInterval(10000)

function update()
  noctalia.runAsync(CHECK, function(result)
    -- twice in a row, so a slow moment doesn't make it flash
    misses = string.find(result.stdout, "signin") and misses + 1 or 0
    barWidget.setVisible(misses >= 2)
  end)
end

function onClick()
  noctalia.runAsync("xdg-open http://detectportal.firefox.com/canonical.html")
end
