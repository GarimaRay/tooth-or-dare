-- Settings you can change without touching the game code.
local GameConfig = {}

-- Audio (swap these ids for any public audio you like)
GameConfig.MUSIC_ASSET = "rbxassetid://1846059805" -- "No Escape A" (APM), tense showdown loop during matches
GameConfig.BITE_ASSET = "rbxassetid://139746096666461" -- bite sound when a player is eliminated
GameConfig.MUSIC_VOLUME = 0.6
GameConfig.LOBBY_MUSIC_ASSET = "rbxassetid://1845913205" -- "Walking On The Beach" (APM), calm island music outside matches
GameConfig.LOBBY_MUSIC_VOLUME = 0.35
GameConfig.BITE_VOLUME = 1.5
GameConfig.TURN_CHIME_ASSET = "rbxassetid://4612374393" -- plays for you when it's your turn
GameConfig.TICK_ASSET = "rbxassetid://134410911353980" -- ticks in the last 5 seconds of your turn
GameConfig.POP_ASSET = "rbxassetid://140323850218372" -- safe tooth pulled

-- VIP match packs. Create these as Developer Products in Creator Hub
-- (your experience > Monetization > Developer Products), then paste each
-- product id below in place of the 0.
GameConfig.VIP_PRODUCTS = {
	{ id = 3744760016, matches = 1, price = 25, name = "1 VIP Match" },
	{ id = 3744760251, matches = 3, price = 60, name = "3 VIP Matches" },
	{ id = 3744760474, matches = 10, price = 175, name = "10 VIP Matches" },
}

-- What a VIP host can pick
GameConfig.VIP_PLAYER_CHOICES = { 2, 3, 4, 5, 6, 7 }
GameConfig.VIP_ROUND_CHOICES = { 1, 3, 5 }

-- Free VIP matches while testing in Studio
GameConfig.STUDIO_TEST_MATCHES = 3

-- party popper on a win
GameConfig.POPPER_ASSET = 8425125865
GameConfig.CHEER_ASSET = 132079977802654

-- "Help Niku Grow" donations. Put each Developer Product id here
-- (Creator Hub > your game > Monetization > Developer Products).
-- id = 0 means not set up yet: the button says "coming soon".
GameConfig.DONATE_PRODUCTS = {
	{ id = 3744799275, robux = 10 },
	{ id = 3744799572, robux = 50 },
	{ id = 3744799805, robux = 100 },
	{ id = 3744799965, robux = 500 },
}

return GameConfig
