-- Путь игрока. biz — сколько заведений, districts — сколько районов под контролем, hq — уровень штаба.
-- men — людей в банде, squad — сколько ходит с боссом, level — до какого уровня можно улучшать.
-- Пятый уровень открывает «Дон», когда у него half заведений Золотой мили.
return {
	{ id = "hooligan",  men = 2,  squad = 2, level = 1 },
	{ id = "chief",     men = 5,  squad = 3, level = 2, biz = 3 },
	{ id = "authority", men = 10, squad = 4, level = 3, biz = 5, hq = 2 },
	{ id = "captain",   men = 20, squad = 5, level = 3, biz = 10, districts = 1 },
	{ id = "don",       men = 40, squad = 6, level = 4, districts = 2, hq = 3 },
	{ id = "godfather", men = 40, squad = 6, level = 5, districts = 4 },
	half = 4,
}
