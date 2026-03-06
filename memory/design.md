# Stellar and Rich

## Main idea
The setting is space trading. The player is a salesman traveling from one planet to another, buying stuff cheap in one place and selling them expensive in the other. The map he traveles is composed from several (like 5-20) planets.

## What player is
The player is, essentialy, is an AI running the business. It has two main things under its control: a salesman and a starship. The saleseman is responsible for prices corrections (for example, they buy cheaper on their home planet, or they can sell some particular items by higher price). The starship is responsible for max cargo player can bye and the speed it travels between planets. Details below.

## What item is
Item is a a piece of something that can be traded, at any degree of freedom. Some examples are:
- gold (universal currency)
- ore
- refined metal
- cogs
- machinery
- crops
- top-grade food
- clones
- organs

Items are counted in tonns - t for short

Items have the following properties:
1. Standart price - a mean price that the galaxy values an item at. Different things will deviate the market price from this central point. Miniman granularity of both price and tonns are 0.1
2. Standart legal status - if the item is considered illigal to trade in the galaxy. Some planets and temporary effects can override this status, but its generaly bad to trade slaves.

For examle, ore:
1. The price is 0.2$ - meaning you can buy 5t of ore using 1t of gold.
2. It is legal to trade ore

Everywhere else X$ means X tons of gold. So you can buy 5t of ore by 1$

At the economic core of the game is the fact, that there are actual converters on the planets, that use recipies to craft some items (and maybe some money) in another items.

## What converter is
Converters have:
1. Input - a set of items that are required to ctaft
2. Output - a set of items that are produced
3. Creation price - a set of items that are required to build the converter. Usually it consists of some adequate resources and a lot of money

For example, an Ore Refinery:
1. Input - 4t ore, 1$
2. Output - 2t refined metal
3. Creation price - 10t cogs, 10t machinery, 30$

Converters are the heart of game economics. Usually a planet would have several converters that would determine what it sells and produces at scale.

Converters are run granularly. So, in a production phase, one converter can be run just once

Mind this, items generators are also converts: they have zero input and produce some output. For example, a mine can produce ore for free!

## What a planet is
Each planet has several features:
- A unique generated name and appearence
- Converters that are already present on the planet
- Same item storage as ships, but with much greater capacity
- Special constant or temporary "laws" that regulate prices of items or their illigal status

Each planet is also connected with some neighbours: these are trade routes. For example, a planet can produce refined metal and sell it to the next planet, that uses it to craft cogs.

When player visits a planet, he can see the exact stats and building on this planet and generalized information about the adjacent ones.

## Main game loop
The game is turn-based. Each turn, first each planet does one of the phases are:
- Extraction - free converters are run
- Production - not free converters are run
- Trade - planets transfer items
- Idle - planets do nothing

Then the player can do the following:
- buy and sell item any number of times
- move to an adjacent planet, this end the turn

## On Game Launch
When the game starts, several objects should be generated:
- A galaxy map with 5-20 planets on 2d plane and their adjacencies
- Each planet should be given its name, initial resources and converters
- Player should be given a basic starting ship and salesman
- Player is placed on a random planet

## What we will cover later:
As this is the initial design, some details will be resolved later, such as:
- player being able to upgrade its ship and replace the salesman
- player being able to construct new converters on planets, changing the economy of the galaxy
- sectors of planets united to strengthen their economy
- random events with various constant and temporary effects
- laws on the planets
- pirates and other illigal factions
- random space descoveries

## Technical Organization
During the initial development, please, make up some basic items, converters, costs and so on to populate and test the game. Still, make the systems easily scalable so that I could easily change and setup it by hand if needed - with config and options file and so on.