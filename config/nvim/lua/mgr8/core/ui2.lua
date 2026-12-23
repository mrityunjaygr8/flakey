vim.o.cmdheight = 0

-- 0.13 moved ui2 message timeout/maxheight into 'messagesopt'.
vim.opt.messagesopt:append({ 'maxheight:50', 'timeout:5000' })

require("vim._core.ui2").enable({
	enable = true,
	msg = {
		targets = {
			default = "msg",
			empty = "cmd",
			bufwrite = "msg",
			confirm = "cmd",
			emsg = "pager",
			echo = "msg",
			echomsg = "msg",
			echoerr = "pager",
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
