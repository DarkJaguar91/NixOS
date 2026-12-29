--!nonstrict
-- yorha-shot keeps yorha-record.pid while it records: the recorder's pid, then
-- the start time in Unix seconds.
local pidfile = (noctalia.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/yorha-record.pid"
local seenPid, seenAt -- start time stand-in for a file without one

local function startedAt()
  if not noctalia.fileExists(pidfile) then
    return nil
  end
  local pid, start = (noctalia.readFile(pidfile) or ""):match("^(%d+)%s*(%d*)")
  -- A file left behind by a crash doesn't count.
  if not pid or not noctalia.fileExists("/proc/" .. pid) then
    return nil
  end
  if pid ~= seenPid then
    seenPid, seenAt = pid, os.time()
  end
  return tonumber(start) or seenAt
end

function update()
  local start = startedAt()
  barWidget.setVisible(start ~= nil)
  if not start then
    return
  end
  local s = math.max(0, os.time() - start)
  local h, m = s // 3600, s // 60 % 60
  barWidget.setText(if h > 0 then string.format("%d:%02d:%02d", h, m, s % 60) else string.format("%02d:%02d", m, s % 60))
end

function onClick()
  -- "stop" never starts one, even if the recording just ended by itself.
  noctalia.runAsync({ "yorha-shot", "stop" })
end

-- yorha-shot calls this when it starts and stops, so the pill doesn't lag.
function onIpc()
  update()
end

barWidget.setGlyph("player-record-filled")
barWidget.setGlyphColor("error")
barWidget.setTooltip("Recording: click to stop")
noctalia.setUpdateInterval(1000)
update()
