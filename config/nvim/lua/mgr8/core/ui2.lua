vim.o.cmdheight = 0

-- 'messagesopt' maxheight/timeout are 0.13+ only; 0.12.7 rejects them (E474).
-- 0.13 rejects the old msg.cmd.height / msg.msg.timeout keys.
if vim.fn.has('nvim-0.13') == 1 then
	vim.opt.messagesopt:append({ 'maxheight:50', 'timeout:5000' })
end

require("vim._core.ui2").enable({
	enable = true,
	msg = {
		target = "msg", -- 0.12 fallback (ignored by 0.13)
		targets = {
			default = "msg", -- 0.13 fallback (ignored by 0.12)
			empty = "cmd",
			bufwrite = "msg",
			confirm = "cmd",
			emsg = "pager",
			echo = "msg",
			echomsg = "msg",
			echoerr = "pager",
			completion = "cmd", -- inert on 0.13; drop after upgrade
			list_cmd = "pager",
			lua_error = "pager",
			lua_print = "msg",
			progress = "pager",
			rpc_error = "pager",
			quickfix = "msg",
			search_cmd = "cmd",
			search_count = "cmd",
			shell_cmd = "pager",
			shell_err = "pager",
			shell_out = "pager",
			shell_ret = "msg",
			undo = "msg",
			verbose = "pager",
			wildlist = "cmd",
			wmsg = "msg",
			typed_cmd = "cmd",
		},
		dialog = {
			height = 0.5,
		},
		msg = {
			height = 0.3,
		},
		pager = {
			height = 0.5,
		},
	},
})
