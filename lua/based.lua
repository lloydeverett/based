
local bit = require("bit")
local band = bit.band
local bor = bit.bor
local rshift = bit.rshift
local lshift = bit.lshift

local vivid = require("based.vivid")

local CHANNEL_INCREMENT = 1

local function numberToBytes(num)
    return
        band(rshift(num, 24), 0xFF),
        band(rshift(num, 16), 0xFF),
        band(rshift(num, 8), 0xFF),
        band(num, 0xFF)
end

local function bytesToNumber(b1, b2, b3, b4)
    return bor(
        lshift(band(b1, 0xFF), 24),
        lshift(band(b2, 0xFF), 16),
        lshift(band(b3, 0xFF), 8),
        band(b4, 0xFF)
    )
end

local function apply_channel_adj(val, channel_adj_l, channel_adj_c, channel_adj_h)
    if val == nil then
        return nil
    end

    local zero, r, g, b = numberToBytes(val)

    r = r / 255
    g = g / 255
    b = b / 255

    local l, c, h = vivid.RGBtoLCH(r, g, b)
    l = l + channel_adj_l
    c = c + channel_adj_c
    h = h + channel_adj_h
    r, g, b = vivid.LCHtoRGB(l, c, h)

    r = math.max(math.min(math.floor(r * 255.0), 255), 0)
    g = math.max(math.min(math.floor(g * 255.0), 255), 0)
    b = math.max(math.min(math.floor(b * 255.0), 255), 0)

    val = bytesToNumber(zero, r, g, b)

    return val
end

local M = {}

if _G.Based == nil then
    _G.Based = {
        baseline = nil,
        channel_adj_l = 0,
        channel_adj_c = 0,
        channel_adj_h = 0,
    }
end

function M.setup(_)
end

function M.get_channel_adj()
    return { _G.Based.channel_adj_l, _G.Based.channel_adj_c, _G.Based.channel_adj_h }
end

function M.set_channel_adj(channel_adj_l, channel_adj_c, channel_adj_h)
    if _G.Based.baseline == nil then
        error("Baseline has not been set")
    end

    _G.Based.channel_adj_l = channel_adj_l
    _G.Based.channel_adj_c = channel_adj_c
    _G.Based.channel_adj_h = channel_adj_h

    for name, hl in pairs(_G.Based.baseline) do
        -- shallow clone hl
        local hl_copy = {}
        for k, v in pairs(hl) do
            hl_copy[k] = v
        end

        -- shift hues
        hl_copy.sp = apply_channel_adj(hl_copy.sp, channel_adj_l, channel_adj_c, channel_adj_h)
        hl_copy.bg = apply_channel_adj(hl_copy.bg, channel_adj_l, channel_adj_c, channel_adj_h)
        hl_copy.fg = apply_channel_adj(hl_copy.fg, channel_adj_l, channel_adj_c, channel_adj_h)

        -- set highlight
        hl_copy.force = true
        vim.api.nvim_set_hl(0, name, hl_copy)
    end
end

function M.offset_channel_adj(offset_adj_l, offset_adj_c, offset_adj_h)
    M.set_channel_adj(
        _G.Based.channel_adj_l + offset_adj_l,
        _G.Based.channel_adj_c + offset_adj_c,
        _G.Based.channel_adj_h + offset_adj_h
    )
end

vim.api.nvim_create_user_command("BasedSetBaseline", function(_)
    _G.Based.baseline = vim.api.nvim_get_hl(0, { })
    _G.Based.channel_adj_l = 0
    _G.Based.channel_adj_c = 0
    _G.Based.channel_adj_h = 0
end, { })

vim.api.nvim_create_user_command("BasedRestoreBaseline", function(_)
    M.set_channel_adj(0, 0, 0)
end, { })

vim.api.nvim_create_user_command("BasedLightnessShiftRight", function(_)
    M.offset_channel_adj(CHANNEL_INCREMENT, 0, 0)
end, { })

vim.api.nvim_create_user_command("BasedLightnessShiftLeft", function(_)
    M.offset_channel_adj(-CHANNEL_INCREMENT, 0, 0)
end, { })

vim.api.nvim_create_user_command("BasedChromaShiftRight", function(_)
    M.offset_channel_adj(0, CHANNEL_INCREMENT, 0)
end, { })

vim.api.nvim_create_user_command("BasedChromaShiftLeft", function(_)
    M.offset_channel_adj(0, -CHANNEL_INCREMENT, 0)
end, { })

vim.api.nvim_create_user_command("BasedHueShiftRight", function(_)
    M.offset_channel_adj(0, 0, CHANNEL_INCREMENT)
end, { })

vim.api.nvim_create_user_command("BasedHueShiftLeft", function(_)
    M.offset_channel_adj(0, 0, -CHANNEL_INCREMENT)
end, { })

return M

