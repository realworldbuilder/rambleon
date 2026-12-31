-- Rambleon: the public side. Another add-on (Forever Guide, which ships this one) can show the journal in its own
-- panel: it asks Rambleon.API for what to draw, and Rambleon.Join(host) makes Rambleon speak and look like it. With
-- nobody joined, Rambleon is its own add-on as before. Saved data is never different.
--
-- host = { Print = f(text),     chat lines go through it, and the login line is left to it
--          Words = f(text),     player-facing text before it is shown, to put the host's command for /ramble
--          Toggle = f(),        /ramble and the key binding open the host's journal instead of Rambleon's panel
--          HidePanel = f(),     hide the host's panel for a picture; returns a function that shows it again
--          Skin = f(frame),     the host's window look, for the chapters window
--          ink, soft, gold }    its text colours, { r, g, b }
local ADDON, ns = ...
local R = _G.Rambleon

R.API = {
  version = 1,
  -- Tonight's numbers in the order they are shown: { { label, text }, ... }; empty before the session starts.
  Stats = function() return ns.UI.StatLines() end,
  -- The newest n things that happened, oldest first: { { time, text }, ... }
  Recent = function(n)
    local out = {}
    for _, ev in ipairs(ns.Journal.RecentEvents(n or 10)) do
      out[#out + 1] = { ns.FormatClock(ev.t), ns.Journal.DescribeEvent(ev) }
    end
    return out
  end,
  Get = function(key) return ns.GetSetting(key) end,
  Set = function(key, value) return ns.SetSetting(key, value) end,
  Mark = function() ns.MarkMoment() end,
  Note = function() ns.UI.PromptNote() end,
  Chapters = function() ns.UI.ToggleChapters() end,
  ChapterCount = function() return ns.UI.ChapterCount() end,
}

function R.Join(host)
  if type(host) ~= "table" or ns.host then return false end
  ns.host = host
  ns.UI.Restyle(host)
  if type(host.name) == "string" then
    BINDING_HEADER_RAMBLEON = host.name
    BINDING_NAME_RAMBLEON_TOGGLE = "Open the journal"
    BINDING_NAME_RAMBLEON_MARK = "Mark a moment in the journal"
  end
  return true
end
