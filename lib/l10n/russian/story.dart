/// What the game tells: lives, jobs, things to buy and goals. The events
/// are in `events.dart`, project and gig names in `jobs.dart`.
const Map<String, String> russianStory = {
  // The career ladder.
  'Trainee': 'Стажёр',
  'Junior': 'Джун',
  'Middle': 'Мидл',
  'Senior': 'Сеньор',
  'Partner': 'Партнёр',
  'General Partner': 'Управляющий партнёр',
  'Executive': 'Гендиректор',

  // Scenarios.
  "Let's go!": 'Поехали!',
  'No goal: live your own way': 'Без цели: живи как хочешь',
  'Fresh start': 'С чистого листа',
  '18 years old, a little cash and a whole life ahead.':
      '18 лет, немного денег и вся жизнь впереди.',
  'Your parents gave you {cash}. Nobody expects anything from you, so '
          'surprise them.':
      'Родители дали тебе {cash}. Никто ничего от тебя не ждёт, так что удиви '
      'их.',
  r'Reach $500 a day in passive income':
      r'Выйти на $500 пассивного дохода в день',
  'Early retirement': 'Ранняя пенсия',
  'Everyone laughs at your plan to stop working young.':
      'Все смеются над твоим планом бросить работу молодым.',
  'You have {cash} and a spreadsheet called "Freedom". Interest, dividends '
          'and businesses count, your own work and team do not.':
      'У тебя {cash} и таблица под названием «Свобода». Считаются проценты, '
      'дивиденды и бизнесы, а своя работа и команда - нет.',
  r'Reach $1,000 a day in passive income':
      'Выйти на \$1\u00A0000 пассивного дохода в день',
  'First million': 'Первый миллион',
  'You made a bet with your rich cousin.':
      'Ты поспорил с богатым двоюродным братом.',
  'You have {cash}, and your cousin says you will never be a millionaire. '
          'Everything you own counts, not only cash.':
      'У тебя {cash}, и брат уверен, что миллионером тебе не быть. Считаются '
      'не только наличные, а всё, что у тебя есть.',
  r'Be worth $1 million': r'Накопить капитал в $1 миллион',
  'Student debt': 'Долг за учёбу',
  'A diploma, a junior job and a big loan.':
      'Диплом, должность джуна и большой кредит.',
  'College is over. You start as a Junior, and you owe {debt}. While you are '
          'in debt you cannot buy anything, and it hurts your health and '
          'happiness. Pay it back within 180 days, or you go to prison.':
      'Учёба позади. Ты начинаешь джуном, и за тобой долг {debt}. Пока он '
      'есть, ничего нельзя купить, а здоровье и счастье падают. Верни его за '
      '180 дней, или сядешь в тюрьму.',
  r'Be worth $100,000': 'Накопить капитал в \$100\u00A0000',
  'Young father': 'Молодой отец',
  'A wife, a baby and very little sleep.': 'Жена, младенец и очень мало сна.',
  'You have {cash}, a wife and a baby. Children cost money every day, but '
          'they make you happy. You promised them a cabin in the woods.':
      'У тебя {cash}, жена и ребёнок. На детей деньги уходят каждый день, '
      'зато с ними ты счастливее. Ты обещал семье домик в лесу.',
  'Buy the cabin in the woods': 'Купить домик в лесу',
  'A happy life': 'Счастливая жизнь',
  'Money is nice. Being happy is the point.':
      'Деньги - это хорошо. Но смысл в счастье.',
  'You have {cash} and a promise to yourself. Every day that ends with '
          'happiness above 70 counts, and they do not have to be in a row.':
      'У тебя {cash} и обещание, данное себе. Считается каждый день, который '
      'ты закончил со счастьем выше 70. Подряд не обязательно.',
  'Collect 3,000 happy days': 'Прожить 3000 счастливых дней',
  'Second chance': 'Второй шанс',
  'Starting over at 45, with a bad back.':
      'Всё сначала в 45, да ещё и с больной спиной.',
  'The company closed and took your savings with it. You have {cash}, weaker '
          "health and your old room at your parents' place. Do not take too "
          'long: after 50, health fades faster.':
      'Компания закрылась и забрала с собой твои сбережения. У тебя {cash}, '
      'не лучшее здоровье и старая комната у родителей. Не тяни: после 50 '
      'здоровье уходит быстрее.',
  'War': 'Война',
  'Your government started a war.': 'Твоё государство начало войну.',
  'Live through it': 'Пережить',
  'You did not choose it, but it changed your life overnight. You have '
          r'{cash}, and $5,000 in an ETF that you cannot touch.':
      'Тебя никто не спрашивал, но жизнь изменилась за одну ночь. У тебя '
      '{cash} и ещё \$5\u00A0000 в ETF, но они заморожены.',
  r'Save $300,000 to start again abroad':
      'Накопить \$300\u00A0000 на новую жизнь за границей',
  'Under attack': 'Под обстрелом',
  'Your neighbor invaded your country.': 'На твою страну напал сосед.',
  'Stay alive': 'Выжить',
  'You have {cash}, a laptop and a cellar. Life goes on between the sirens.':
      'У тебя {cash}, ноутбук и подвал. Жизнь идёт от сирены до сирены.',
  'Open your own company': 'Открыть свою компанию',
  'Laid off': 'Сокращение',
  '"We are a family here." Not anymore.': '«Мы тут одна семья». Уже нет.',
  'Carry the box home': 'Унести коробку домой',
  'Ten years in one company fit into one box. You have {cash} and plenty of '
          'experience.':
      'Десять лет в одной компании поместились в одну коробку. У тебя {cash} '
      'и вагон опыта.',
  r'Be worth $500,000': 'Накопить капитал в \$500\u00A0000',
  'Lockdown': 'Карантин',
  'Two weeks at home, they said.': '«Всего две недели дома», - говорили они.',
  'Lock the door': 'Запереть дверь',
  'The streets are empty and the bread is homemade. You have {cash} and a '
          'very good view of the wall.':
      'Улицы пусты, хлеб домашний. У тебя {cash} и отличный вид на стену.',
  r'Be worth $250,000': 'Накопить капитал в \$250\u00A0000',
  'Melting money': 'Деньги тают',
  'Bread costs more after lunch.': 'После обеда хлеб дороже, чем до обеда.',
  'Make it last': 'Растянуть подольше',
  'You have {cash}. By next year it will buy a sandwich. Spend it on '
          'something that earns.':
      'У тебя {cash}. Через год этого хватит на бутерброд. Потрать их на то, '
      'что приносит доход.',
  'Replaced by AI': 'Тебя заменил ИИ',
  'It does your job, and it never sleeps.':
      'Он делает твою работу и никогда не спит.',
  'It even wrote your goodbye card. You have {cash}. If you cannot beat the '
          'machines, own a few.':
      'Даже прощальную открытку тебе написал он. У тебя {cash}. Не можешь '
      'победить машины - купи парочку.',
  'Weak heart': 'Слабое сердце',
  'The doctor used the word "careful" six times.':
      'Врач шесть раз сказал слово «осторожно».',
  'Take it slowly': 'Не спешить',
  'You have {cash} and a heart that needs rest. Money buys good food and good '
          'doctors, but earning it takes energy.':
      'У тебя {cash} и сердце, которому нужен покой. За деньги есть хорошая '
      'еда и хорошие врачи, но на заработок нужны силы.',
  'Live to see 50': 'Дожить до 50',

  // What hard times change.
  'Stocks, options and ETFs are blocked. Nobody knows for how long.':
      'Акции, опционы и ETF заблокированы. Никто не знает, надолго ли.',
  'Happiness never gets above 50.': 'Счастье не поднимается выше 50.',
  'Foreign companies left: no large projects, gigs pay half, and some '
          'businesses are gone.':
      'Иностранные компании ушли: больших проектов нет, за подработки платят '
      'вдвое меньше, части бизнесов больше нет.',
  'Strangers online hate you for your passport.':
      'Незнакомцы в сети ненавидят тебя за паспорт.',
  'Every 365 days there is a 5% chance you are sent to the front. Half of '
          'those sent do not come back.':
      'Каждые 365 дней есть риск 5%, что тебя отправят на фронт. Половина '
      'оттуда не возвращается.',
  'Electricity works 15 hours a day, so your team and businesses earn a '
          'third less.':
      'Свет есть 15 часов в сутки, поэтому команда и бизнесы зарабатывают на '
      'треть меньше.',
  'You cannot leave the house, or you will be mobilized: no trips, runs or '
          'friends.':
      'Из дома нельзя выходить, иначе мобилизуют: ни поездок, ни пробежек, ни '
      'друзей.',
  'You earn 25% less per tap.': 'За тап ты получаешь на 25% меньше.',
  'No job': 'Нет работы',
  'Without a job you earn 60% less per tap.':
      'Без работы ты получаешь за тап на 60% меньше.',
  'Job offers come now and then. Take one, or hold out for more.':
      'Иногда приходят предложения о работе. Соглашайся или жди получше.',
  'Nobody helps you with the bills.': 'С расходами никто не помогает.',
  'For 730 days you cannot go out: no trips, runs or friends.':
      '730 дней нельзя выходить: ни поездок, ни пробежек, ни друзей.',
  'You earn 20% less per tap.': 'За тап ты получаешь на 20% меньше.',
  'Everyone orders in, so gigs pay double.':
      'Все заказывают на дом, поэтому за подработки платят вдвое больше.',
  'Prices rise every day, adding 40% a year on top of normal inflation.':
      'Цены растут каждый день: ещё 40% в год сверх обычной инфляции.',
  'Your pay catches up only once a year.':
      'Зарплата догоняет их только раз в год.',
  'Cash and bank savings lose value fast. Things that earn money keep theirs.':
      'Наличные и вклады быстро обесцениваются. То, что приносит доход, - '
      'нет.',
  'AI': 'ИИ',
  'Work by hand is worth half: 50% less per tap.':
      'Ручной труд подешевел вдвое: на 50% меньше за тап.',
  'Machines are cheap: your team and businesses earn 50% more.':
      'Машины дёшевы: команда и бизнесы зарабатывают на 50% больше.',
  'Doctor says no': 'Врач запретил',
  'Your health falls 10 times faster. Food and health care decide how long '
          'you live.':
      'Здоровье падает в 10 раз быстрее. Сколько ты проживёшь, решают еда и '
      'лечение.',
  'You have at most 70 energy.': 'Энергии не бывает больше 70.',
  'No energy drinks, no runs, no overtime.':
      'Никаких энергетиков, пробежек и переработок.',

  // Where to live.
  'The big city': 'Большой город',
  'Everyone is in a hurry, so you hurry too.': 'Все куда-то спешат, и ты тоже.',
  'Abroad': 'За границей',
  'Nobody can say your name, but the pay is good.':
      'Никто не может выговорить твоё имя, зато платят хорошо.',
  'Near your family': 'Рядом с семьёй',
  'Lunch is on Sunday at one. It is not optional.':
      'Обед в воскресенье в час. Явка обязательна.',

  // Career upgrades.
  'Micro job': 'Мелкие задачи',
  'Small tasks for small money': 'Маленькая работа за маленькие деньги',
  'Online course': 'Онлайн-курс',
  'Learn a new skill in the evenings': 'Учишься новому по вечерам',
  'Certificate': 'Сертификат',
  'Proof that you know your stuff': 'Доказывает, что ты в теме',
  'Networking': 'Знакомства',
  'Meet the people who hire': 'Ты знаешь тех, кто нанимает',
  'Mentor': 'Наставник',
  'Someone senior shows you the shortcuts':
      'Кто-то опытный показывает короткие пути',
  'MBA': 'MBA',
  'Business school on weekends': 'Бизнес-школа по выходным',
  'Side project': 'Свой проект',
  'Something of your own after hours': 'Кое-что своё после работы',
  'Conference talks': 'Выступления',
  'Speak on stage and get noticed': 'Выходишь на сцену, и тебя замечают',
  'Leadership program': 'Курс для руководителей',
  'Learn to run teams and budgets': 'Учишься управлять людьми и бюджетами',
  'Expert consulting': 'Консультации',
  'Companies pay for your advice': 'Компании платят за твои советы',
  'Published book': 'Своя книга',
  'Your name on the cover': 'Твоё имя на обложке',
  'Patent': 'Патент',
  'You invented something useful': 'Ты придумал кое-что полезное',
  'Client portfolio': 'База клиентов',
  'Big clients follow you': 'Крупные клиенты идут за тобой',
  'Personal brand': 'Личный бренд',
  'People listen when you speak': 'Когда ты говоришь, тебя слушают',
  'Board seats': 'Советы директоров',
  'Advise other companies from the top': 'Советуешь компаниям с самого верха',
  'Fundraising': 'Привлечение денег',
  'Investors trust you with their money': 'Инвесторы доверяют тебе свои деньги',
  'Deal flow': 'Поток сделок',
  'The best deals come to you first': 'Лучшие сделки сначала приносят тебе',
  'Circle of advisors': 'Круг советников',
  'Sharp people who tell you the truth': 'Умные люди, которые говорят правду',
  'Global expansion': 'Выход на мир',
  'Open offices around the world': 'Открываешь офисы по всему миру',
  'Acquisitions': 'Поглощения',
  'Buy the competition': 'Покупаешь конкурентов',
  'Big vision': 'Большая мечта',
  'The press quotes you, the market follows':
      'Пресса тебя цитирует, рынок идёт следом',

  // Tools.
  'Ergonomic chair': 'Удобное кресло',
  'Work longer without a sore back.': 'Работаешь дольше, и спина не болит.',
  'Noise-canceling headphones': 'Наушники с шумоподавлением',
  'Focus anywhere.': 'Сосредоточишься где угодно.',
  'Better laptop': 'Ноутбук получше',
  'No more waiting for it to wake up.': 'Больше не ждёшь, пока он проснётся.',
  'Fast internet': 'Быстрый интернет',
  'Upload work in seconds.': 'Всё загружается за секунды.',

  // How to live.
  'Housing': 'Жильё',
  'Food': 'Еда',
  'Health care': 'Лечение',
  'Vacations': 'Отпуск',
  "Parents' couch": 'Диван у родителей',
  'Free, but Mom asks every day when you are moving out.':
      'Бесплатно, но мама каждый день спрашивает, когда ты съедешь.',
  "A friend's couch": 'Диван у друга',
  'Free, but his girlfriend asks every day when you are moving out.':
      'Бесплатно, но его девушка каждый день спрашивает, когда ты съедешь.',
  'Shared room': 'Комната на двоих',
  'Half of a room. The other half plays drums.':
      'Половина комнаты. Вторая половина играет на барабанах.',
  'Studio': 'Студия',
  'One room with everything in it. Small, but yours.':
      'Одна комната, и в ней всё. Маленькая, зато своя.',
  '2-room apartment': 'Двухкомнатная квартира',
  'A real bedroom means real sleep.': 'Своя спальня - настоящий сон.',
  'House with a yard': 'Дом с двором',
  'Mortgage, tax and a lawn that never stops growing.':
      'Ипотека, налоги и газон, который растёт без остановки.',
  'Instant noodles': 'Лапша быстрого приготовления',
  'Cheap and fast. Your body keeps the receipts.':
      'Дёшево и быстро. Желудок всё запоминает.',
  'Cook at home': 'Готовить дома',
  'Fresh groceries and a pan you know well.':
      'Свежие продукты и проверенная сковородка.',
  'Home and eating out': 'Дома и в кафе',
  'Good groceries and a restaurant twice a week.':
      'Хорошие продукты и ресторан два раза в неделю.',
  'Healthy meal plan': 'Доставка здоровой еды',
  'Fresh, balanced meals delivered every day.':
      'Каждый день привозят свежее и полезное.',
  'Personal chef': 'Личный повар',
  'Someone else cooks, and it is delicious.':
      'Готовит кто-то другой, и это очень вкусно.',
  'None': 'Никакого',
  'Hope nothing happens.': 'Авось пронесёт.',
  'Pharmacy': 'Аптека',
  'Painkillers, vitamins and a walk-in clinic now and then.':
      'Обезболивающее, витамины и изредка врач.',
  'Basic insurance': 'Простая страховка',
  'A bronze plan. It covers the big things.':
      'Бронзовый полис. Покрывает самое серьёзное.',
  'Good insurance': 'Хорошая страховка',
  'A gold plan with checkups and a dentist.':
      'Золотой полис: обследования и даже стоматолог.',
  'Premium clinic': 'Дорогая клиника',
  'Your own doctor, on call.': 'Свой врач, всегда на связи.',
  'Stay home': 'Остаться дома',
  'No trips. The couch is a destination too.':
      'Никаких поездок. Диван - тоже направление.',
  'Camping': 'Поход с палаткой',
  'A tent, a lake and mosquitoes.': 'Палатка, озеро и комары.',
  'Week away in the US': 'Неделя в своей стране',
  'A road trip or a week at the beach.': 'На машине или неделя на пляже.',
  'Abroad twice a year': 'За границу два раза в год',
  'Passport stamps and food you cannot pronounce.':
      'Штампы в паспорте и еда, которую не выговорить.',
  'World tour': 'Вокруг света',
  'Business class and five-star hotels.':
      'Бизнес-класс и пятизвёздочные отели.',

  // Boosts.
  'Quick boosts': 'Быстрая помощь',
  'Things to do': 'Чем заняться',
  'Things to own': 'Что купить домой',
  'Coffee': 'Кофе',
  'A quick lift. The second and third cups help less, and a crash slows '
          'energy refill by 25% for a day and a half.':
      'Быстро бодрит. Вторая и третья чашки слабее, а потом будет откат: '
      'полтора дня энергия восстанавливается на 25% медленнее.',
  'Energy drink': 'Энергетик',
  'A big jolt of energy. Your heart is not a fan.':
      'Мощный заряд бодрости. Сердце не в восторге.',
  'Candy': 'Конфеты',
  'Sugar makes you happy, a bit less with every piece.':
      'От сахара ты счастлив, но с каждой конфетой чуть меньше.',
  'Pizza night': 'Вечер с пиццей',
  'Greasy, cheesy and worth it.': 'Жирно, сырно и того стоит.',
  'Vitamins': 'Витамины',
  'A six-month supply. Health falls 10% slower while it lasts.':
      'Запас на полгода. Пока не кончатся, здоровье падает на 10% медленнее.',
  'Spa day': 'День в спа',
  'Massage, sauna, silence. You come back a new person.':
      'Массаж, сауна, тишина. Возвращаешься другим человеком.',
  'Sleep in': 'Отоспаться',
  'A lazy day and a half in bed: no tapping, but energy refills 5 times as '
          'fast.':
      'Полтора дня в кровати: тапать нельзя, зато энергия восстанавливается в '
      '5 раз быстрее.',
  'Go for a run': 'Пробежка',
  'Nobody enjoys it, but health falls 15% slower for a month.':
      'Это никому не нравится, зато месяц здоровье падает на 15% медленнее.',
  'Gym session': 'Тренировка',
  'Lift things, feel good: health falls 25% slower for a month.':
      'Поднял тяжёлое - молодец: месяц здоровье падает на 25% медленнее.',
  'Meditate': 'Медитация',
  'Breathe in, breathe out. Health falls 5% slower for a month.':
      'Вдох, выдох. Месяц здоровье падает на 5% медленнее.',
  'See friends': 'Встреча с друзьями',
  'Drinks, stories and laughs.': 'Напитки, истории и смех.',
  'Checkup': 'Обследование',
  'The doctor catches problems early: health falls 20% slower for a year.':
      'Врач находит проблемы заранее: год здоровье падает на 20% медленнее.',
  'Good mattress': 'Хороший матрас',
  'Real sleep at last: energy refills 10% faster.':
      'Наконец-то настоящий сон: энергия восстанавливается на 10% быстрее.',
  'Coffee machine': 'Кофемашина',
  'Coffee costs 80% less and no longer makes you crash.':
      'Кофе на 80% дешевле, и больше никакого отката.',
  'Standing desk': 'Стол для работы стоя',
  'Better for your body, worse for your typing. You sleep better and stay '
          'healthier, but work is a bit slower. Switch it off any time.':
      'Телу лучше, печатать хуже. Ты крепче спишь и меньше болеешь, но '
      'работаешь чуть медленнее. Можно выключить в любой момент.',
  'Game console': 'Игровая приставка',
  'One more match. +0.25 happiness a month.':
      'Ещё одна катка. +0,25 к счастью в месяц.',
  'Home gym': 'Домашний спортзал',
  'Gym sessions are free and take only 15 energy.':
      'Тренировки бесплатны и отнимают всего 15 энергии.',
  'Cat': 'Кот',
  'Ignores you lovingly. +0.75 happiness a month; food and litter add a '
          'little to your living costs.':
      'Игнорирует тебя с любовью. +0,75 к счастью в месяц. Корм и наполнитель '
      'немного добавят к расходам.',

  // Skills.
  'Stocks': 'Акции',
  'Better picks: more growth, smaller swings. Level 5 opens Stocks and '
          'Dividend stocks.':
      'Выбираешь лучше: больше роста, меньше качки. Уровень 5 открывает '
      'акции и дивидендные акции.',
  'Bonds': 'Облигации',
  'More interest, fewer defaults. Level 3 opens Bonds.':
      'Больше процентов, меньше неуплат. Уровень 3 открывает облигации.',
  'ETFs': 'Фонды ETF',
  'Cheaper funds: +0.2% a year per level. Level 3 opens ETFs.':
      'Фонды дешевле: +0,2% в год за уровень. Уровень 3 открывает ETF.',
  'Options': 'Опционы',
  'Level 10 opens Options.': 'Уровень 10 открывает опционы.',
  'Crypto': 'Крипта',
  'More good years, lower chance of losing it all. Level 10 opens Crypto.':
      'Больше удачных лет, меньше шанс потерять всё. Уровень 10 открывает '
      'крипту.',
  'Focus': 'Концентрация',
  '+5% money per tap per level.': '+5% денег за тап за каждый уровень.',
  'Frugality': 'Бережливость',
  '-3% living costs per level.': '-3% расходов на жизнь за каждый уровень.',
  'Negotiation': 'Переговоры',
  '+10% gig pay per level.': '+10% к оплате подработок за каждый уровень.',
  'Relationships': 'Отношения',
  'The woman you love makes you 10% happier per level.':
      'С любимой женщиной ты счастливее: +10% за каждый уровень.',
  'Parenting': 'Воспитание',
  'Children cost 5% less and bring 10% more joy per level.':
      'За каждый уровень дети обходятся на 5% дешевле и радуют на 10% больше.',
  'Tax knowledge': 'Знание налогов',
  '+3% business income per level, legally.':
      '+3% к доходу бизнесов за уровень, и всё законно.',

  // Investments.
  'Steady interest, paid every day': 'Спокойные проценты каждый день',
  'You lend money to governments and big companies, and they pay you '
          'interest every day. The price dips when interest rates rise and '
          'climbs when they fall. Once in a while a borrower cannot pay you '
          'back.':
      'Ты даёшь в долг государствам и большим компаниям, а они каждый день '
      'платят проценты. Когда ставки растут, цена падает, и наоборот. Изредка '
      'должник не может вернуть деньги.',
  'ETF': 'ETF',
  'The 500 biggest US companies in one fund':
      '500 крупнейших компаний США в одном фонде',
  'One purchase spreads your money over the 500 biggest US companies, so it '
          'follows the whole market: up in most years, with a few painful '
          'crashes along the way. Dividends are put back in for you.':
      'Одна покупка делит деньги между 500 крупнейшими компаниями США, '
      'поэтому фонд идёт за всем рынком: почти каждый год вверх, но иногда '
      'больно падает. Дивиденды сразу вкладываются обратно.',
  'Dividend stocks': 'Дивидендные акции',
  'Steady companies that pay you cash':
      'Спокойные компании, которые платят деньгами',
  'Big, steady companies like food makers and utilities. They move less than '
          'the market and pay generous dividends in cash, about twice a year.':
      'Большие спокойные компании: еда, свет, вода. Качает их меньше, чем '
      'рынок, а щедрые дивиденды приходят деньгами около двух раз в год.',
  'Growth companies: bigger swings, bigger gains':
      'Растущие компании: сильнее качает, больше прибыль',
  'Fast-growing companies. They rise and fall harder than the market and can '
          'beat it over many years. Small dividends, paid in cash.':
      'Быстро растущие компании. Они взлетают и падают сильнее рынка и за '
      'много лет могут его обогнать. Небольшие дивиденды деньгами.',
  'Digital coins: wild swings, can crash to zero':
      'Цифровые монеты: дикие скачки, может рухнуть до нуля',
  'In most years it goes nowhere or falls. Now and then it multiplies. A coin '
          'can also collapse to zero overnight.':
      'Почти каждый год стоит на месте или падает. Иногда вырастает в разы. А '
      'может и обнулиться за ночь.',
  '30-day bets on the market going up or down':
      'Ставки на рост или падение рынка на 30 дней',
  'A contract that bets the stock market goes up, or down, within 30 days. It '
          'moves about 10 times as hard as the market and loses a little '
          'value every day as time runs out. At the end it is worth nothing '
          'if the market went the wrong way, and up to 5x if it moved a lot '
          'your way. Sell it any time.':
      'Контракт, который ставит на рост или падение рынка за 30 дней. Его '
      'качает примерно в 10 раз сильнее рынка, и каждый день он понемногу '
      'дешевеет. Если рынок пошёл не туда, в конце он не стоит ничего, а если '
      'сильно в твою сторону - до 5x. Продать можно в любой момент.',

  // Team.
  'Hire': 'Нанять',
  'Your businesses': 'Твои бизнесы',
  'Businesses for sale': 'Бизнесы на продажу',
  'Your dreams': 'Твои мечты',
  'Assistant': 'Ассистент',
  'Answers the mail you keep avoiding.':
      'Отвечает на письма, от которых ты прячешься.',
  'Bright graduate': 'Толковый выпускник',
  'Knows every shortcut and tells you about them.':
      'Знает все горячие клавиши и рассказывает о каждой.',
  'Project manager': 'Менеджер проектов',
  'Turns your ideas into a calendar.': 'Превращает твои идеи в календарь.',
  'Sales lead': 'Глава продаж',
  'Could sell you your own desk.': 'Продаст тебе твой же стол.',
  'Operations director': 'Операционный директор',
  'Runs the office better than you did.': 'Управляет офисом лучше, чем ты.',
  'Your successor': 'Твой преемник',
  'Reminds you of yourself, only calmer.': 'Вылитый ты, только спокойнее.',

  // Businesses.
  'Vending machines': 'Торговые автоматы',
  'They never call in sick.': 'Никогда не берут больничный.',
  'Food truck': 'Фургон с едой',
  'The line is the best advertising.': 'Очередь - лучшая реклама.',
  'Rental apartment': 'Квартира в аренду',
  'A small apartment with a tenant who pays on time.':
      'Небольшая квартира и жилец, который платит вовремя.',
  'Car wash': 'Автомойка',
  'People pay you to use your water.': 'Люди платят тебе за воду.',
  'Online course site': 'Сайт с курсами',
  'You recorded it once. It sells while you sleep.':
      'Записал один раз, а продаётся, пока ты спишь.',
  'Laundromat': 'Прачечная',
  'You keep every sock left behind.': 'Все забытые носки теперь твои.',
  'Coffee shop': 'Кофейня',
  'You finally get coffee at cost.': 'Наконец-то кофе по себестоимости.',
  'Your own company': 'Своя компания',
  'Your name on the door, your coffee in the kitchen.':
      'Твоё имя на двери, твой кофе на кухне.',
  'Neighborhood gym': 'Спортзал у дома',
  'Most members come once, in January.':
      'Большинство приходит один раз. В январе.',
  'A second product': 'Второй продукт',
  'The first one was not a fluke.': 'Первый не был случайностью.',
  'Self-storage': 'Склад для вещей',
  'Rent from things people forgot they own.':
      'Люди забыли об этих вещах, но платят за них.',
  'Office in a new city': 'Офис в новом городе',
  'Same company, new skyline.': 'Та же компания, новый вид из окна.',
  'Apartment building': 'Доходный дом',
  'Forty tenants, one leaky pipe.': 'Сорок жильцов и одна текущая труба.',
  'Franchise': 'Франшиза',
  'Other people open your offices and pay you for it.':
      'Другие открывают твои офисы и сами тебе за это платят.',
  'Factory': 'Завод',
  'It hums all night, and so does your account.':
      'Гудит всю ночь. Твой счёт тоже.',
  'Boutique hotel': 'Бутик-отель',
  'The tiny soaps are included.': 'Крошечное мыло включено.',
  'Investment fund': 'Инвестфонд',
  'People pay you to say "it depends".':
      'Тебе платят за слова «смотря как посмотреть».',
  'Movie studio': 'Киностудия',
  'Explosions pay better than dialogue.':
      'Взрывы приносят больше, чем диалоги.',
  'Vineyard': 'Виноградник',
  'Slow money with a very good view.': 'Медленные деньги с красивым видом.',
  'Shopping mall': 'Торговый центр',
  'Everyone gets lost and buys something.':
      'Все теряются и что-нибудь покупают.',
  'Offices worldwide': 'Офисы по всему миру',
  'Somewhere it is always Monday morning.':
      'Где-нибудь всегда утро понедельника.',
  'Airline': 'Авиакомпания',
  'You always get the window seat.': 'Место у окна всегда твоё.',
  'Buy your biggest rival': 'Купить главного конкурента',
  'They were very polite about it.': 'Они восприняли это очень вежливо.',
  'TV network': 'Телеканал',
  'Your show gets renewed every year.': 'Твою передачу продлевают каждый год.',
  'A tower with your name': 'Башня с твоим именем',
  'Fifty floors of rent.': 'Пятьдесят этажей аренды.',
  'Electric car brand': 'Марка электромобилей',
  'Quiet cars, loud profits.': 'Тихие машины, громкая прибыль.',
  'Your own bank': 'Свой банк',
  'Now you are the one offering 0.5%.': 'Теперь это ты предлагаешь 0,5%.',
  'Chip factory': 'Завод микрочипов',
  'Tiny products, enormous invoices.': 'Крошечный товар, огромные счета.',
  'Space company': 'Космическая компания',
  'Your satellites pass overhead every 90 minutes.':
      'Твои спутники пролетают над головой каждые 90 минут.',
  'Hotel on the moon': 'Отель на Луне',
  'Great view of Earth. Breakfast floats.':
      'Отличный вид на Землю. Завтрак улетает.',

  // Dreams.
  'Good bicycle': 'Хороший велосипед',
  'The wind is free.': 'Ветер бесплатно.',
  'Guitar': 'Гитара',
  'Four chords are enough.': 'Четырёх аккордов хватит.',
  'Your first car': 'Первая машина',
  'It rattles, but it is yours.': 'Дребезжит, зато своя.',
  'A garden': 'Огород',
  'Tomatoes that taste of tomatoes.': 'Помидоры со вкусом помидоров.',
  'Cabin in the woods': 'Домик в лесу',
  'No signal. That is the point.': 'Связи нет. В этом и смысл.',
  'Sailboat': 'Яхта',
  'The two best days: buying it and today.':
      'Два лучших дня: день покупки и сегодня.',
  'Villa by the sea': 'Вилла у моря',
  'You can hear the waves from the kitchen.': 'Волны слышно прямо с кухни.',
  'Your own charity': 'Свой благотворительный фонд',
  'A school, a well, a hundred thank-you letters.':
      'Школа, колодец и сотня писем со словом «спасибо».',
  'Soccer club': 'Футбольный клуб',
  'You always knew better than the coach.': 'Ты всегда знал лучше тренера.',
  'Museum wing': 'Зал в музее',
  'Your name in brass, spelled right.': 'Твоё имя на табличке, и без ошибок.',
  'Private island': 'Личный остров',
  'Population: you and one stubborn goat.':
      'Население: ты и одна упрямая коза.',
  'A trip to orbit': 'Полёт на орбиту',
  'All your problems fit behind your thumb.':
      'Все твои проблемы можно закрыть одним пальцем.',

  // Deals and projects.
  // Also how hard an achievement is.
  'Medium': 'Среднее',
  'Small': 'Маленький',
  'Large': 'Большой',
  'Safe': 'Надёжная',
  'A sound business that needs cash': 'Крепкий бизнес, которому нужны деньги',
  'Balanced': 'Средняя',
  'A growing company with a good story':
      'Растущая компания с красивой историей',
  'Bold': 'Рискованная',
  'Two students and a very big idea': 'Два студента и очень большая идея',

  // The store.
  'Pocket money': 'Карманные деньги',
  r'Cash worth 50% of your net worth (at least $500).':
      r'Деньги: 50% твоего капитала (но не меньше $500).',
  "Grandma slipped it into your pocket. Don't tell Mom.":
      'Бабушка сунула в карман. Маме не говори.',
  'Inheritance': 'Наследство',
  r'Cash worth 250% of your net worth (at least $5,000).':
      'Деньги: 250% твоего капитала (но не меньше \$5\u00A0000).',
  'I am an African prince and need to stash my millions of dollars.':
      'Я африканский принц, и мне срочно нужно спрятать мои миллионы.',
  'Golden briefcase': 'Золотой портфель',
  'Double all money from tapping, forever.':
      'Вдвое больше денег за тапы, навсегда.',
  "It's not heavy. It's full of opportunities.":
      'Он не тяжёлый. Он полон возможностей.',
  "Boss's cousin": 'Племянник босса',
  'You are promoted to the next role right away, and your tap income rises by '
          '50% for good. Can be bought only once.':
      'Тебя сразу повышают до следующей ступени, а доход за тап навсегда '
      'растёт на 50%. Купить можно только один раз.',
  'I love nepotism.': 'Обожаю кумовство.',
  'In the zone': 'В потоке',
  'Your tap income doubles for 30 seconds.':
      '30 секунд ты получаешь вдвое больше за тап.',
  'Headphones on, phone face down.': 'Наушники надеты, телефон экраном вниз.',
  'Lucky coin': 'Счастливая монетка',
  'Cash worth 500 taps plus a day of passive income, now.':
      'Деньги сразу: 500 тапов и день пассивного дохода.',
  'Found it on the sidewalk. Heads, you win.':
      'Нашёл на тротуаре. Орёл - и ты выиграл.',

  // Achievements.
  'Hard worker': 'Трудяга',
  'Tap 1,000 times.': 'Сделай 1000 тапов.',
  'Tireless': 'Неутомимый',
  'Tap 10,000 times.': 'Сделай 10\u00A0000 тапов.',
  'Workhorse': 'Рабочая лошадка',
  'Tap 100,000 times.': 'Сделай 100\u00A0000 тапов.',
  'Legend': 'Легенда',
  'Tap 1,000,000 times.': 'Сделай 1\u00A0000\u00A0000 тапов.',
  'Moving up': 'Пошёл в гору',
  'Get promoted to Junior.': 'Стань джуном.',
  'Middle of the pack': 'Крепкий середняк',
  'Get promoted to Middle.': 'Стань мидлом.',
  'Seniority': 'Старший по званию',
  'Get promoted to Senior.': 'Стань сеньором.',
  'Name on the door': 'Имя на двери',
  'Get promoted to Partner.': 'Стань партнёром.',
  'Corner office': 'Угловой кабинет',
  'Get promoted to Executive.': 'Стань гендиректором.',
  'Treat yourself': 'Побаловал себя',
  'Buy a one-time item.': 'Купи любой инструмент.',
  'Fully equipped': 'Во всеоружии',
  'Own every one-time item.': 'Купи все инструменты.',
  'Side hustle': 'Деньги на стороне',
  'Do 5 gigs.': 'Сделай 5 подработок.',
  'Saver': 'Копилка',
  'Put money in the bank.': 'Положи деньги в банк.',
  'Money that works': 'Деньги работают',
  r'Earn $100 in bank interest.': r'Получи $100 процентов в банке.',
  'Four digits': 'Четыре цифры',
  r'Have $1,000 in cash.': 'Держи на руках \$1\u00A0000.',
  'Five digits': 'Пять цифр',
  r'Have $10,000 in cash.': 'Держи на руках \$10\u00A0000.',
  'Made it a year': 'Год позади',
  'Get through your first 365 days.': 'Проживи первые 365 дней.',
  'Freedom in sight': 'Свобода рядом',
  'Turn your result without working positive: passive income that covers all '
          'your living costs.':
      'Выйди в плюс без работы: пусть пассивный доход покроет все расходы на '
      'жизнь.',
  'Six figures': 'Шесть цифр',
  r'Reach a net worth of $100,000.': 'Накопи капитал в \$100\u00A0000.',
  'Eight figures': 'Восемь цифр',
  r'Reach a net worth of $10,000,000.':
      'Накопи капитал в \$10\u00A0000\u00A0000.',
  'Home sweet home': 'Дом, милый дом',
  'Live in a house with a yard.': 'Поживи в доме с двором.',
  'A good year': 'Хороший год',
  'Keep happiness above 70 for 365 days in a row.':
      'Держи счастье выше 70 целых 365 дней подряд.',
  'Dividend collector': 'Собиратель дивидендов',
  r'Receive $10,000 in dividends.': 'Получи \$10\u00A0000 дивидендов.',
  'A decade later': 'Десять лет спустя',
  'Live for 10 years.': 'Проживи 10 лет.',
  'Financially free': 'Финансово свободен',
  'Have passive income cover all your living costs for 365 days in a row.':
      'Пусть пассивный доход покрывает все расходы 365 дней подряд.',
  'Fit at sixty-five': 'В форме в шестьдесят пять',
  'Reach age 65 with health of 50 or more.':
      'Доживи до 65 со здоровьем не ниже 50.',
  'Never borrowed': 'Никому не должен',
  'Stay out of debt for 3,000 days in a row.':
      'Не влезай в долги 3000 дней подряд.',
  'Know-it-all': 'Всезнайка',
  'Learn every skill to its top level.': 'Прокачай все навыки до максимума.',
  'On time': 'Точно в срок',
  'Finish a project before its deadline.': 'Закончи проект до срока.',
  'Reliable': 'Надёжный',
  'Finish 50 projects.': 'Закончи 50 проектов.',
  'The closer': 'Довожу до конца',
  'Finish 300 projects.': 'Закончи 300 проектов.',
  'The boss now': 'Теперь ты босс',
  'Hire your first team member.': 'Найми первого человека в команду.',
  'Dream team': 'Команда мечты',
  'Hire the whole team.': 'Найми всю команду.',
  'Money while you sleep': 'Деньги во сне',
  'Own a business.': 'Купи бизнес.',
  'Business empire': 'Бизнес-империя',
  'Own 8 businesses.': 'Владей 8 бизнесами.',
  'Living a little': 'Для души',
  'Buy 3 dreams.': 'Исполни 3 мечты.',
  'Nothing left to want': 'Больше нечего желать',
  'Buy every dream.': 'Исполни все мечты.',
  'Never a dull day': 'Ни дня без приключений',
  'Answer 10 life events.': 'Сделай выбор в 10 событиях.',
  'Full house': 'Полный дом',
  'Find the woman you love and have children.':
      'Найди любимую женщину и заведи детей.',
  'A nose for business': 'Чутьё на деньги',
  'Win 5 deals.': 'Выиграй 5 сделок.',
  'Tap to freedom': 'Дотапал до свободы',
  'Retire.': 'Уйди на покой.',
};
