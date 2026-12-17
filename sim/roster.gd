extends RefCounted
# Body stats and spell presentation are shared by the simulation, shop and HUD.
const HEROES = [
	{ "name":"Varkan", "title":"The Dark Warrior", "role":"Fighter / Tank",
		"hp":1060, "mp":320, "ad":67, "ap":0, "armor":37, "ward":32,
		"reach":52, "speed":111, "interval":0.87, "crit":0.08, "color":"ff8658",
		"passive":"Blood iron", "trait":"Below half health, blows heal for 22% of damage.",
		"skills":[["Iron split",4,24,66,"Heavy blow cleaves nearby foes."],
		["Bulwark",11,44,0,"Absorb damage for four seconds."],
		["Grave quake",8,38,109,"Slam the ground and stun nearby foes."],
		["Kingsbane",26,75,130,"Crush a wide circle and heal per foe."]]},
	{ "name":"Nyxara", "title":"The Shadow Mage", "role":"Mage",
		"hp":710, "mp":480, "ad":47, "ap":33, "armor":17, "ward":27,
		"reach":174, "speed":109, "interval":1.02, "crit":0.05, "color":"ce94ff",
		"passive":"Soul well", "trait":"Basic hits restore mana and deal bonus magic damage.",
		"skills":[["Umbral bolt",4,32,237,"Fire a bolt that slows the target."],
		["Starfall",8,56,214,"Burst at the target and stun nearby foes."],
		["Rift step",10,45,126,"Blink in the direction of movement."],
		["Eventide",25,110,215,"Call a lingering storm for six pulses."]]},
	{ "name":"Kael", "title":"The Silent Assassin", "role":"Assassin",
		"hp":785, "mp":350, "ad":60, "ap":0, "armor":22, "ward":20,
		"reach":46, "speed":131, "interval":0.61, "crit":0.14, "color":"4fe6d5",
		"passive":"First blood", "trait":"Striking from stealth or after a lull adds damage.",
		"skills":[["Dusk lunge",6,29,147,"Dash to a foe and pierce their armor."],
		["Vanish",13,47,0,"Enter stealth and gain speed for three seconds."],
		["Rend",7,35,72,"Strike a nearby foe three times."],
		["Death mark",24,80,105,"Execute a foe. Missing health adds damage."]]}
]
