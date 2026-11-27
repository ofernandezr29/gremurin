-- Gremurin palette from Gigi's real design: charcoal jacket, hood orange, red lining,
-- yellow patch, silver zipper, blonde/brown hair, red-pink eyes, black X tape.
GREM = {
    bg0     = "121315",
    bg1     = "1c1d21",
    bg2     = "2a2b31",
    hair    = "5a3a28",
    caramel = "e3c28c",
    cream   = "fff4e6",
    ink     = "0d0d10",
    orange  = "fb9a2c",
    orange2 = "ffc06a",
    yellow  = "ffcf3f",
    rose    = "ff4f6d",
    pink    = "ff8fab",
    red     = "c8172f",
    silver  = "c9ccd3",
    blonde  = "f3d9a4",
}

function grem_rgba(name, alpha)
    return "rgba(" .. GREM[name] .. (alpha or "ff") .. ")"
end
