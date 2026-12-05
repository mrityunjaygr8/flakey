-- Rex keymap and actions mirroring config/wezterm/wezterm.lua.
--
-- The Rex server reads this file, so the same keys resolve for every connected
-- client. Client defaults sit below this layer; a shortcut recorded in Rex
-- Rune's Settings still wins over it.

-- Hosts shared with every Rex Rune client. The local server reports these in
-- hosts.list, and Rune syncs them read-only when sync_shared_hosts is on. Each
-- machine omits its own record: Rune already has that machine as its local
-- Unix host, and a second tailnet record would duplicate the label.
local function current_host()
  local file = io.open("/etc/hostname", "r")
  if file then
    local name = (file:read("*l") or ""):gsub("%s+$", "")
    file:close()
    return name
  end
  return (os.getenv("HOSTNAME") or ""):gsub("%s+$", "")
end

local me = current_host()
local tailnet_hosts = {
  ["black-coral"] = "ssh://mgr8@black-coral.tail07cfb.ts.net",
  ["kharkanas"] = "ssh://mgr8@kharkanas.tail07cfb.ts.net",
  ["arr"] = "ssh://arr@arr.tail07cfb.ts.net",
  ["vlcm-bastion"] = "ssh://ubuntu@vlcm-bastion.tail07cfb.ts.net",
  ["inference-pro4500"] = "ssh://ubuntu@inference-pro4500.tail07cfb.ts.net",
}

for label, endpoint in pairs(tailnet_hosts) do
  if label ~= me then
    rex.host({
      label = label,
      endpoints = { endpoint },
    })
  end
end

-- Panes: the smart-splits-nvim WezTerm plugin's bindings. h/j/k/l mean
-- left/down/up/right; Ctrl moves focus and Ctrl+Shift resizes. As in WezTerm,
-- forward the focus chord to Neovim when it owns the pane so its own split
-- navigation keeps working; otherwise move Rex's focus.
local function editor_focused()
  local process = rex.block.call("com.superlogical.terminal", "process", {})
  if process == nil then
    return false
  end
  local foreground = process.foreground or process.child
  local name = foreground and foreground.name or ""
  return name == "nvim" or name == "vim" or name == "vi"
end

local function focus_or_forward(direction)
  return function(ctx)
    if editor_focused() then
      return false
    end
    rex.session.focus_direction({
      session_id = ctx.session_id,
      direction = direction,
    })
    return true
  end
end

rex.bind("ctrl+h", focus_or_forward("left"))
rex.bind("ctrl+j", focus_or_forward("down"))
rex.bind("ctrl+k", focus_or_forward("up"))
rex.bind("ctrl+l", focus_or_forward("right"))
rex.bind("ctrl+shift+h", "pane.resize", { direction = "left" })
rex.bind("ctrl+shift+j", "pane.resize", { direction = "down" })
rex.bind("ctrl+shift+k", "pane.resize", { direction = "up" })
rex.bind("ctrl+shift+l", "pane.resize", { direction = "right" })

-- Tabs are windows in Rex. Match WezTerm's Ctrl+Shift+T/W and tab cycling.
rex.bind("ctrl+shift+t", "client.tab.new")
rex.bind("ctrl+shift+w", "client.tab.close")
rex.bind("ctrl+tab", "client.tab.next")
rex.bind("ctrl+shift+tab", "client.tab.previous")
rex.bind("ctrl+shift+right", "client.tab.next")
rex.bind("ctrl+shift+left", "client.tab.previous")

-- WezTerm's SplitVertical / SplitHorizontal.
rex.bind("ctrl+shift+enter", "pane.split", { direction = "right" })
rex.bind("ctrl+alt+enter", "pane.split", { direction = "down" })

-- Keep pane zoom on WezTerm's Ctrl+Shift+Z after reclaiming Ctrl+Shift+Enter.
rex.bind("ctrl+shift+z", "pane.zoom")

-- WezTerm maps Ctrl+Backspace to 0x17 (Ctrl+W) so fish and readline delete a
-- word. Send the key to the PTY directly, bypassing this keymap.
rex.bind("ctrl+backspace", "pane.send_key", { key = "ctrl+w" })

-- WezTerm's wezterm-sesh: one picker over existing sessions and ranked zoxide
-- directories. Picking a directory creates a session there and shows it.
rex.action({
  name = "sesh",
  title = "Sesh: Session or Directory",
  description = "Switch to a session, or open a new one at a zoxide directory.",
  category = "Sessions",
  keywords = "workspace zoxide project switch",
  run = function(ctx)
    local items = {}

    local listed, list_err = rex.call("session.list")
    if listed == nil then
      error(list_err, 0)
    end
    for _, session in ipairs(listed.sessions or {}) do
      items[#items + 1] = {
        id = session.session_id,
        title = session.label,
        subtitle = "session",
        icon = "terminal",
      }
    end

    local zoxide = rex.exec({ "zoxide", "query", "-l" }, { timeout = 3 })
    if zoxide and zoxide.ok then
      local seen = {}
      local count = 0
      for dir in zoxide.stdout:gmatch("[^\r\n]+") do
        if dir ~= "" and not seen[dir] then
          seen[dir] = true
          count = count + 1
          items[#items + 1] = {
            id = "dir:" .. dir,
            title = dir:match("([^/]+)/*$") or dir,
            subtitle = dir,
            icon = "folder",
          }
          if count >= 500 then break end
        end
      end
    end

    if #items == 0 then
      return
    end

    local pick = rex.ui.pick({
      title = "Sesh",
      placeholder = "Session or zoxide directory",
      items = items,
    })
    if pick == nil then
      return
    end

    if pick:sub(1, 4) == "dir:" then
      local dir = pick:sub(5)
      local label = dir:match("([^/]+)/*$") or "project"
      if #label > 128 then
        label = label:sub(1, 128)
      end
      local created, create_err = rex.call("session.create", {
        label = label,
        initial_windows = {
          {
            layout = rex.layout.block({
              flavor = "com.superlogical.terminal.shell",
              -- The server creates this session itself, so it would otherwise
              -- use the service account's login shell (bash).
              options = { cwd = dir, shell = "fish" },
            }),
          },
        },
      })
      if created == nil then
        error(create_err, 0)
      end
      rex.client.queue("session.select", { session_id = created.session_id })
    else
      rex.client.queue("session.select", { session_id = pick })
    end
  end,
})

rex.bind("ctrl+shift+s", "sesh")

-- Program Resume: after a restart (reboot, server restart), Rex starts these
-- programs again in their pane and directory instead of a bare shell. Rex
-- only ships rules for AI agents that report themselves; `detect = true`
-- lets it recognise the foreground program from its command line. A rule
-- matches only the exact argument shape it names, plus the flags it lists,
-- so anything else still comes back as a shell. Check with `rex config check`.
local any = rex.match.any
local function resume(name, rule)
  rule.detect = true
  rex.set("resume.trust." .. name, rule)
end

-- Editors and TUIs. nvim with no file, or one or two paths.
resume("nvim", { command = { "nvim" } })
resume("nvim_1", { command = { "nvim", any } })
resume("nvim_2", { command = { "nvim", any, any } })
resume("lazygit", { command = { "lazygit" } })
resume("lazydocker", { command = { "lazydocker" } })
resume("btm", { command = { "btm" } })
resume("bat", {
  command = { "bat", any },
  flags = {
    ["-p"] = "keep", ["--plain"] = "keep",
    ["-l"] = { action = "keep", values = 1 }, ["--language"] = { action = "keep", values = 1 },
    ["--paging"] = { action = "keep", values = 1 },
  },
})

-- Agents reopen the directory's last session instead of a blank one. op's
-- binary rewrites its argv to the wrapped store path, so match that name.
local agent_flags = { ["-c"] = "drop", ["--continue"] = "drop" }
resume("op", { command = { ".opencode2-wrapped_" }, flags = agent_flags, run = { "op", "--continue" } })
resume("pi", { command = { "pi" }, flags = agent_flags, run = { "pi", "--continue" } })

-- Dev servers and workers.
resume("pnpm_dev", { command = { "pnpm", "dev" } })
resume("pnpm_run_dev", { command = { "pnpm", "run", "dev" } })

local function value_flags(names)
  local flags = {}
  for _, name in ipairs(names) do
    flags[name] = { action = "keep", values = 1 }
  end
  return flags
end

local uv_flags = value_flags({ "--env-file" })
resume("runserver", { command = { "uv", "run", "manage.py", "runserver" }, flags = uv_flags })
resume("runserver_addr", { command = { "uv", "run", "manage.py", "runserver", any }, flags = uv_flags })

local celery_flags = value_flags({
  "--env-file", "-A", "--app", "-l", "--loglevel", "-Q", "--queues",
  "-c", "--concurrency", "-P", "--pool",
})
celery_flags["-B"] = "keep"
celery_flags["--beat"] = "keep"
resume("celery", { command = { "uv", "run", "celery", any }, flags = celery_flags })
