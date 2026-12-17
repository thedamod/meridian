extends RefCounted
## Coordinates are in a 1280 x 720 room. Platforms use [left, floor, width, optional depth].
## Spawn, exit and cell positions are floor contacts. Other points are centers.
const ROOMS = [
	{
		"name":"The spillway", "start":Vector2(158,524), "exit":Vector2(1140,424),
		"ground":[[-40,524,492], [854,424,470]],
		"anchors":[[627,334,326]], "spark":Vector2(664,140),
		"hint":"Catch the ring while running right. Jump as you swing up the far side.",
	},
	{
		"name":"Stepping stones", "start":Vector2(116,558), "exit":Vector2(1160,408),
		"ground":[[-40,558,315], [432,500,226], [846,408,486]],
		"spikes":[[557,500,64]], "spark":Vector2(826,287),
		"hint":"Hold SPACE to jump. At the second gap, dash diagonally with W + D + SHIFT.",
		"pad":"Hold A to jump. At the second gap, aim up and right and press B to dash.",
	},
	{
		"name":"The sluice", "start":Vector2(122,560), "exit":Vector2(1150,248),
		"ground":[[-40,560,470], [811,248,510]],
		"anchors":[[588,340,343]], "spark":Vector2(414,276),
		"hint":"Hold one direction through the turn. Leap from the upper half.",
	},
	{
		"name":"Suspension", "start":Vector2(132,506), "exit":Vector2(1160,406),
		"ground":[[-40,506,404], [992,406,332]],
		"hooks":[[546,274,445],[866,200,400]], "spark":Vector2(734,211),
		"hint":"E   grapple to the gold pin        Keep moving right and tap E again",
		"pad":"X   grapple to the gold pin        Keep moving right and tap X again",
	},
	{
		"name":"Water clock", "start":Vector2(110,520), "exit":Vector2(1160,380),
		"ground":[[-40,520,425], [978,380,350]],
		"anchors":[[536,320,314]], "hooks":[[910,194,375]], "spark":Vector2(533,147),
		"turns":true, "hint":"Complete one orbit to power the door. Tap E to transfer to the pin.",
		"pad":"Complete one orbit to power the door. Tap X to transfer to the pin.",
	},
	{
		"name":"The generator", "start":Vector2(108,545), "exit":Vector2(1160,468),
		"ground":[[-40,545,650], [760,468,560]], "cell":Vector2(313,545),
		"plate":Vector2(898,468), "spark":Vector2(692,399),
		"hint":"F   pick up the cell        Jump across and drop it on the brass plate",
		"pad":"Y   pick up the cell        Jump across and drop it on the brass plate",
	},
	{
		"name":"Chimney", "start":Vector2(130,562), "exit":Vector2(1150,230),
		"ground":[[-40,562,615],[612,230,720]], "walls":[[575,230,37,332]],
		"spikes":[[899,230,97]], "spark":Vector2(543,190),
		"hint":"Hold C against the mint wall and press W to climb. Release C at the lip.",
		"pad":"Hold LB against the mint wall and push up. Release LB at the lip.",
	},
	{
		"name":"Pressure valve", "start":Vector2(105,538), "exit":Vector2(1158,322),
		"ground":[[-40,538,456],[898,322,426]], "pad_at":Vector2(326,538),
		"spark":Vector2(722,214),
		"hint":"Tap F on the launcher for its preset arc. Hold F and aim with WASD to steer.",
		"pad":"Tap Y on the launcher for its preset arc. Hold Y and aim with the right stick.",
	},
	{
		"name":"Undertow", "start":Vector2(112,462), "exit":Vector2(1160,270),
		"ground":[[-40,462,413], [1004,270,320]],
		"flow":[Vector2(418,525),Vector2(630,530),Vector2(766,232),Vector2(982,179)],
		"spark":Vector2(710,342),
		"hint":"Walk off the edge into the current. Steer across the stream to reach the shard.",
	},
	{
		"name":"The flywheel", "start":Vector2(114,550), "exit":Vector2(1150,200),
		"ground":[[-40,550,372],[976,200,350]],
		"hooks":[[478,333,425]], "anchors":[[694,295,292]], "spark":Vector2(708,130),
		"turns":true, "hint":"Grapple into range, then catch the ring. Charge the door and leap high.",
	},
	{
		"name":"Air shaft", "start":Vector2(119,548), "exit":Vector2(1150,234),
		"ground":[[-40,548,490],[823,234,515]], "lift":Rect2(389,106,286,528),
		"spark":Vector2(533,147),
		"hint":"The violet shaft reverses gravity. Move right near the top and dash across.",
	},
	{
		"name":"Transit", "start":Vector2(105,540), "exit":Vector2(1145,370),
		"ground":[[-40,540,342], [468,466,192,60], [854,370,470]],
		"cell":Vector2(227,540), "plate":Vector2(963,370), "spark":Vector2(781,316),
		"hint":"Carry the cell over both gaps. Dash near the top of your jump.",
	},
	{
		"name":"Binary stars", "start":Vector2(96,530), "exit":Vector2(1188,279),
		"ground":[[-40,530,281],[1078,279,255]],
		"anchors":[[410,353,312],[853,289,282]], "spark":Vector2(839,120),
		"turns":true, "hint":"Power both rings. Leap from the first, then catch the second in midair.",
	},
	{
		"name":"Sunward", "start":Vector2(104,566), "exit":Vector2(1150,220),
		"ground":[[-40,566,394], [1022,220,310]],
		"pad_at":Vector2(270,566), "hooks":[[985,138,380]],
		"anchors":[[697,307,253]], "turns":true, "spark":Vector2(689,466),
		"hint":"Launch into the ring. Complete a turn, then grapple to the high pin.",
	},
	{
		"name":"Meridian", "start":Vector2(98,352), "exit":Vector2(1170,208),
		"ground":[[-40,352,286], [1058,208,268]],
		"flow":[Vector2(295,433),Vector2(392,534),Vector2(571,493),Vector2(586,371)],
		"anchors":[[743,282,279]], "hooks":[[1027,151,350]], "turns":true,
		"spark":Vector2(776,119), "hint":"Ride the current, power the last ring and reach the observatory.",
	},
]
