@tool
class_name GroceryProducts
extends RefCounted

## What GroceryFixture puts on the shelves. Patterns are GroceryMeshes.PRODUCT_SHADER's.

## Theme -> products: [mesh, width, height, depth, pattern, [[colour, second colour], ...]].
static var THEMES := {
	&"cereal": [
		[&"pack", 0.2, 0.32, 0.08, 1, _c(["e0a526/fff3cf", "c8372d/ffe9a8", "2f6fb5/ffffff", "3f8f4a/fdf6d8", "7b4a9e/f6e6ff"])],
		[&"pack", 0.16, 0.24, 0.07, 1, _c(["b5763a/fbeacb", "d9d2bf/8c3b2a", "e07b2d/fff4dc"])],
		[&"bag", 0.2, 0.28, 0.1, 1, _c(["caa46a/fdf5e2", "5f8f55/f7f3dd"])]],
	&"pasta": [
		[&"bag", 0.15, 0.26, 0.08, 1, _c(["e2c15a/1f4e8c", "d9b24e/a83226", "e6cf86/2d6b3c"])],
		[&"bottle", 0.1, 0.22, 0.1, 3, _c(["b8321f/f3ead2", "a52a1c/2f5d34", "c9552a/f7e7b0"])],
		[&"pack", 0.1, 0.28, 0.06, 1, _c(["1f4e8c/f4e7c3", "a83226/f6eed8"])]],
	&"canned": [
		[&"can", 0.1, 0.13, 0.1, 2, _c(["b92f26/fff1d0", "3c7d3f/f5f0d6", "d98b23/7a2a1c", "2f5f9e/ffffff", "c9b24a/355e2c"])],
		[&"can", 0.12, 0.08, 0.12, 2, _c(["2b6aa3/f2c94c", "a8342b/ffffff"])],
		[&"can", 0.13, 0.17, 0.13, 2, _c(["c23b2c/f7e3b5", "4e7f3a/fff7da"])]],
	&"snacks": [
		[&"bag", 0.22, 0.31, 0.13, 1, _c(["d2342a/ffd84d", "e6b422/b02a1f", "2e7dbd/ffffff", "3d9147/fff2b3", "e0702a/fff1cf", "6f4a9b/ffe27a"])],
		[&"can", 0.09, 0.26, 0.09, 2, _c(["c22d25/ffe08a", "3a8a45/ffffff", "e09a24/7a2419"])],
		[&"pack", 0.18, 0.12, 0.09, 1, _c(["5a3421/f1d9a5", "b03a5b/fff0f4", "2b5c8f/f6e6bd"])]],
	&"drinks": [
		[&"bottle", 0.1, 0.33, 0.1, 3, _c(["4a1d12/c9281f", "3f9a45/f2f2e6", "e37a1f/2c7a3b", "bfe0ea/2b74b5", "e8d94a/2f7d3a"])],
		[&"can", 0.07, 0.13, 0.07, 2, _c(["c9281f/ffffff", "2356a0/dfe7ef", "3f9a45/f5f5d5", "20242a/5fd35a"])],
		[&"pack", 0.1, 0.25, 0.08, 3, _c(["e88a25/fff6da", "8f2f55/fbe9ef", "cfd94a/3d7a35"])]],
	&"baking": [
		[&"pack", 0.14, 0.22, 0.1, 1, _c(["efe9da/2c5a94", "e9dfc6/a8342b", "f2ede2/3d7d45"])],
		[&"bottle", 0.06, 0.13, 0.06, 3, _c(["a34a1d/20242a", "6f7d33/20242a", "c99a2b/20242a", "7a2a1c/20242a"])],
		[&"bottle", 0.09, 0.3, 0.09, 3, _c(["d8b63a/f4efd8", "8c9a35/f1ead0", "c99a2b/2f5d34"])]],
	&"coffee": [
		[&"bag", 0.13, 0.25, 0.1, 1, _c(["3a241a/d9b26a", "7a2419/f2e3c4", "20242a/c9a24a", "54663a/f2e8cf"])],
		[&"can", 0.11, 0.15, 0.11, 2, _c(["7a2f1a/f3d9a0", "24402f/e9d9a8"])],
		[&"pack", 0.15, 0.12, 0.08, 1, _c(["3d7d45/f7f1d8", "c9a02e/6f2a1a", "8f3550/f9e8ee", "2f6f86/f2f2e0"])]],
	&"cleaning": [
		[&"bottle", 0.11, 0.3, 0.09, 3, _c(["2f7fc4/ffffff", "3fa45a/fff6c4", "e88a25/ffffff", "8b54b0/f3e6fb", "e5d63b/2b6aa3"])],
		[&"jug", 0.16, 0.32, 0.12, 3, _c(["2b64ad/f2b632", "e8eef2/2b74b5", "d2452f/ffffff"])],
		[&"pack", 0.2, 0.28, 0.1, 1, _c(["2f7fc4/ffe04d", "d8342b/ffffff", "3fa45a/ffffff"])]],
	&"care": [
		[&"bottle", 0.07, 0.2, 0.06, 3, _c(["f2f0ea/c98fa6", "7fb9c9/ffffff", "c9a7d4/ffffff", "2f4a66/d9c48a", "9cc48a/f7f7ee"])],
		[&"pack", 0.24, 0.3, 0.14, 1, _c(["f4f6f8/5a9fd4", "f6f2f4/d47fa3", "eef4ee/6fae7c"])],
		[&"pack", 0.18, 0.06, 0.05, 1, _c(["ffffff/c9281f", "ffffff/2b74b5", "d7efe4/2f8a5c"])]],
	&"pet": [
		[&"bag", 0.26, 0.36, 0.13, 1, _c(["b8862f/fff0cc", "8c2f26/f7e2bb", "2f5f86/f6f0d8"])],
		[&"can", 0.1, 0.11, 0.1, 2, _c(["7b4a9e/f2e6c0", "c97a24/fff4da", "3d7d6a/f4eed6"])]],
	&"dairy": [
		[&"carton", 0.1, 0.27, 0.1, 1, _c(["f6f7f8/2b64ad", "f6f7f8/c9342b", "f6f4ea/3d8a4a", "e9d9c2/6f3f22"])],
		[&"jug", 0.16, 0.3, 0.16, 3, _c(["f3f6f8/2b74b5", "f3f6f8/3d9a50", "f3f6f8/c9342b"])],
		[&"can", 0.09, 0.1, 0.09, 2, _c(["f2f2f0/c94f7a", "f2f2f0/e0a526", "f2f2f0/4a86c4"])],
		[&"pack", 0.15, 0.07, 0.1, 1, _c(["f0cf57/2b5c8f", "f5e7b0/b0392c"])],
		[&"pack", 0.28, 0.08, 0.11, 1, _c(["c9bfae/8a5a3a", "b9cfc0/3d6b4a"])]],
	&"frozen": [
		[&"pack", 0.28, 0.28, 0.05, 1, _c(["b02a22/ffe9b0", "2f6b3a/fff2cf", "2b4f8c/ffffff"])],
		[&"bag", 0.22, 0.28, 0.09, 1, _c(["3d8f4a/ffffff", "2f74b5/ffffff", "d9822b/fff4d9"])],
		[&"can", 0.13, 0.15, 0.13, 2, _c(["f3e2c9/7a4a2a", "f4c9d4/b0325a", "cfe6dc/2f7a55"])],
		[&"pack", 0.24, 0.18, 0.06, 1, _c(["2a5a9c/ffd95a", "c2402f/ffffff"])]],
	&"chilled_meat": [
		[&"pack", 0.2, 0.15, 0.05, 1, _c(["d98a80/ffffff", "b8433a/fff1d8", "e7b3a6/8c2f26"])],
		[&"pack", 0.14, 0.22, 0.05, 1, _c(["c9605a/f6e7c8", "a83a30/ffffff", "e09a6a/5a2a1a"])],
		[&"pack", 0.24, 0.1, 0.1, 1, _c(["e8a07c/2f5f86", "f0b59a/2b7a7a"])]],
}

## Loose fruit and vegetables: [mesh, width, height, depth, pattern, colour, second colour].
static var PRODUCE := [
	[&"ball", 0.11, 0.11, 0.11, 0, Color("c22a20"), Color.BLACK],      # red apples
	[&"ball", 0.11, 0.11, 0.11, 0, Color("e8861c"), Color.BLACK],      # oranges
	[&"crescent", 0.22, 0.06, 0.16, 0, Color("ecc932"), Color.BLACK],  # bananas
	[&"ball", 0.24, 0.19, 0.24, 7, Color("7fb04a"), Color("a9cf6a")],  # lettuce
	[&"ball", 0.1, 0.09, 0.1, 0, Color("cf3122"), Color.BLACK],        # tomatoes
	[&"cone", 0.26, 0.055, 0.055, 0, Color("e8741c"), Color.BLACK],    # carrots
	[&"ball", 0.08, 0.08, 0.1, 0, Color("ead43c"), Color.BLACK],       # lemons
	[&"roll", 0.3, 0.07, 0.07, 0, Color("3f7a33"), Color.BLACK],       # cucumbers
	[&"ball", 0.13, 0.09, 0.1, 7, Color("b08a55"), Color("8f6c3e")],   # potatoes
	[&"ball", 0.11, 0.11, 0.11, 0, Color("8fbf3a"), Color.BLACK],      # green apples
	[&"roll", 0.22, 0.1, 0.1, 0, Color("4a2352"), Color.BLACK],        # aubergines
	[&"ball", 0.11, 0.12, 0.11, 0, Color("e0b020"), Color.BLACK],      # peppers
	[&"ball", 0.3, 0.24, 0.26, 5, Color("2f6b33"), Color("8fc06a")],   # melons
	[&"ball", 0.09, 0.08, 0.09, 0, Color("6f2a55"), Color.BLACK],      # plums
	[&"ball", 0.1, 0.09, 0.1, 7, Color("a8552f"), Color("c9824a")],    # onions
	[&"ball", 0.2, 0.18, 0.2, 7, Color("7a3a6f"), Color("9c5a90")],    # red cabbage
]


## "colour/second" strings to colour pairs.
static func _c(pairs: Array) -> Array:
	return pairs.map(func(p: String) -> Array: return [Color(p.get_slice("/", 0)), Color(p.get_slice("/", 1))])
