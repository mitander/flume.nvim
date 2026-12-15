local function read_all(path)
    local file = assert(io.open(path, "rb"))
    local content = file:read("*a")
    file:close()
    return content
end

local function keyset(values)
    local result = {}
    for _, value in ipairs(values) do
        result[value] = true
    end
    return result
end

local function sorted_keys(values)
    local result = vim.tbl_keys(values)
    table.sort(result)
    return table.concat(result, ",")
end

local function color_number(hex)
    return tonumber(hex:sub(2), 16)
end

local function luminance(hex)
    local function channel(offset)
        local value = tonumber(hex:sub(offset, offset + 1), 16) / 255
        return value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * channel(2) + 0.7152 * channel(4) + 0.0722 * channel(6)
end

local function contrast(a, b)
    local lighter = math.max(luminance(a), luminance(b))
    local darker = math.min(luminance(a), luminance(b))
    return (lighter + 0.05) / (darker + 0.05)
end

return {
    read_all = read_all,
    keyset = keyset,
    sorted_keys = sorted_keys,
    color_number = color_number,
    luminance = luminance,
    contrast = contrast,
}
