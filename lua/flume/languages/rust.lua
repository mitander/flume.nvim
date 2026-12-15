local M = {}

function M.highlights()
    return {
        -- The Rust query extension gives macro names and bangs precedence over
        -- upstream exception/debug captures without recoloring keywords such as try.
        ["@flume.macro.rust"] = { link = "@function.macro.rust" },
        -- Receiver self is a binding, not a built-in literal. Module-path self
        -- retains the query's more specific module capture.
        ["@variable.builtin.rust"] = { link = "@variable" },
        -- The Rust query calls Some, None, Ok and Err built-in constants.
        -- Give these prelude variants the same ink as resolved enum members.
        ["@constant.builtin.rust"] = { link = "Type" },
        ["@lsp.type.const.rust"] = { link = "Constant" },
        ["@lsp.type.enumMember.rust"] = { link = "Type" },
    }
end

return M
