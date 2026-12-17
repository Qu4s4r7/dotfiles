-- modules/background/init.lua

return {
    name = "background",

    window = {
        layer = "background",
        anchor = "all",
        width = 0,
        height = 0,
        exclusive = false,
        interactive = false,
        live = false,
    },

    render = function()
        return Image {
            path = config.background.wallpaper,
            width = "fill",
            height = "fill",
            fit = "cover",
        }
    end,
}