/// The life events: what happens, the answers and how they turn out.
///
/// A child's name is typed by the player, so it only stands where Russian
/// needs no ending: `{Name}` is always the subject or an address.
/// `{girl|он|она}` picks the word for a son or a daughter.
const Map<String, String> russianEvents = {
  // Everyday life.
  'A lost wallet': 'Потерянный кошелёк',
  'There is a wallet on the bus seat, full of cash. No one is looking.':
      'На сиденье в автобусе лежит кошелёк, полный денег. Никто не смотрит.',
  'Find the owner': 'Найти хозяина',
  'The owner cries with relief and buys you dinner.':
      'Хозяин плачет от радости и угощает тебя ужином.',
  'The owner insists on a reward.': 'Хозяин настаивает на вознаграждении.',
  'Keep the cash': 'Забрать деньги',
  'Easy money. You sleep badly.': 'Лёгкие деньги. Спишь ты плохо.',
  'Party next door': 'Вечеринка у соседей',
  'Music, laughter and the smell of pizza. You are invited.':
      'Музыка, смех и запах пиццы. Тебя зовут.',
  'Go!': 'Иду!',
  'Best night in months. Tomorrow will hurt.':
      'Лучший вечер за полгода. Завтра будет плохо.',
  'Try to sleep instead': 'Попробовать уснуть',
  'You slept 4 hours. The bass came through the wall until three.':
      'Ты поспал 4 часа. Басы долбили через стену до трёх ночи.',
  'You slept 5 hours. They know one song, and now you do too.':
      'Ты поспал 5 часов. Они знают только одну песню. Теперь ты тоже.',
  'You slept 6 hours. Somebody finally found the volume button.':
      'Ты поспал 6 часов. Кто-то наконец нашёл кнопку громкости.',
  'You slept 7 hours. The earplugs did their job.':
      'Ты поспал 7 часов. Беруши не подвели.',
  'You slept 8 hours. You wake up fresh. Your neighbors do not.':
      'Ты поспал 8 часов и проснулся бодрым. Соседи - нет.',
  'Coffee on the keyboard': 'Кофе на клавиатуре',
  'Your computer makes a sound computers should not make.':
      'Ноутбук издаёт звук, который они издавать не должны.',
  'Get it repaired': 'Отнести в ремонт',
  'As good as new, and it smells of mocha.':
      'Как новенький, только пахнет капучино.',
  'Work around it': 'И так сойдёт',
  'The letter E is gone. Work is slow for two months.':
      'Буква «О» больше не нажимается. Два месяца рабта идёт медленн.',
  'A friend needs money': 'Другу нужны деньги',
  'An old friend asks for a loan to open a food truck.':
      'Старый друг просит в долг: хочет открыть фургон с едой.',
  'Lend it': 'Дать в долг',
  'He hugs you and drives off. The truck makes a strange noise.':
      'Он обнимает тебя и уезжает. Фургон подозрительно стучит.',
  'You believed in him when nobody else did.':
      'Ты поверил в него, когда не верил никто.',
  'A friend who owes you money may stop calling.':
      'Друг, который тебе должен, может перестать звонить.',
  'Help on weekends instead': 'Лучше помогать по выходным',
  'You serve tacos and laugh a lot.': 'Ты раздаёшь тако и много смеёшься.',
  'Say no': 'Отказать',
  'An awkward silence follows.': 'Повисает неловкая тишина.',
  'Money between friends often ends the friendship.':
      'Деньги между друзьями часто убивают дружбу.',
  'He thought you were the one he could ask.':
      'Он думал, что хотя бы тебя можно попросить.',
  'A big push at work': 'Аврал на работе',
  'The boss asks who can stay late for the next two months.':
      'Босс спрашивает, кто готов задерживаться ближайшие два месяца.',
  'Count me in': 'Я готов',
  'Overtime pay, and too many instant noodles.':
      'Платят сверхурочные. Лапши быстрого приготовления стало слишком много.',
  'I have a life': 'У меня есть жизнь',
  'You go home on time and feel good.': 'Ты уходишь вовремя, и тебе хорошо.',
  'Your post went viral': 'Твой пост разлетелся',
  'Two million people read what you wrote at 2 in the morning.':
      'Два миллиона человек прочитали то, что ты написал в два часа ночи.',
  'Sell something quickly': 'Быстро что-нибудь продать',
  'Mugs. You sold mugs.': 'Кружки. Ты продал кружки.',
  'The mugs had a typo.': 'На кружках была опечатка.',
  'Answer the comments': 'Отвечать на комментарии',
  'You made a name for yourself. Better work comes in.':
      'О тебе узнали. Теперь предлагают работу получше.',
  'City marathon': 'Городской марафон',
  'A colleague signed you up. "It will be fun."':
      'Коллега тебя записал. «Будет весело».',
  'Train and run it': 'Подготовиться и бежать',
  'You finish! Not first. But you finish.':
      'Ты добежал! Не первым. Но добежал.',
  'Your knee gives up at kilometer 30.': 'На 30-м километре сдалось колено.',
  'Hold the water bottles': 'Подавать воду',
  'You cheer until you lose your voice.':
      'Ты болеешь за всех, пока не срываешь голос.',
  'A headhunter calls': 'Звонит хедхантер',
  'Another company offers more money and a plant for your desk.':
      'Другая компания предлагает больше денег и цветок на стол.',
  'Use it to ask for a raise': 'Попросить прибавку у своих',
  'It works. Your pay is better for months.':
      'Сработало. Несколько месяцев тебе платят больше.',
  'Your boss is offended. Dull tasks for a while.':
      'Босс обиделся. Пока тебе достаётся самое скучное.',
  'Stay loyal': 'Остаться верным',
  'Your boss hears about it and smiles.': 'Босс узнаёт об этом и улыбается.',
  'Running on empty': 'Сил больше нет',
  'You stare at the screen and cannot remember what day it is.':
      'Ты смотришь в экран и не можешь вспомнить, какой сегодня день.',
  'Take a week off': 'Взять неделю отдыха',
  'You read a whole book. You feel human again.':
      'Ты прочитал целую книгу. Снова чувствуешь себя человеком.',
  'Push through': 'Перетерпеть',
  'It passes, but it takes something with it.':
      'Прошло, но что-то забрало с собой.',
  "A good night's sleep was enough.": 'Хватило одной спокойной ночи.',
  'Recession': 'Кризис',
  'Companies close, clients wait and everyone is nervous.':
      'Компании закрываются, клиенты ждут, все на нервах.',
  'Learn something new': 'Научиться новому',
  'When business returns, you are ahead of everyone.':
      'Когда всё оживает, ты впереди всех.',
  'Cut costs and wait': 'Затянуть пояс и ждать',
  'Half a year of smaller checks.': 'Полгода зарплата меньше обычной.',
  'Tax audit': 'Налоговая проверка',
  'A polite letter asks for seven years of receipts.':
      'В вежливом письме просят показать чеки за семь лет.',
  'Hire an accountant': 'Нанять бухгалтера',
  'The accountant even found a mistake in your favor.':
      'Бухгалтер даже нашёл ошибку в твою пользу.',
  'Do it yourself': 'Разобраться самому',
  'Every receipt was in a shoebox. Phew.':
      'Все чеки нашлись в коробке из-под обуви. Фух.',
  'You forgot one year. There is a fine.': 'Один год ты забыл. Вот и штраф.',
  'A box from a great-aunt': 'Посылка от двоюродной бабушки',
  'You met her twice. She left you a dusty painting.':
      'Вы виделись два раза. Она оставила тебе пыльную картину.',
  'Have it valued': 'Отнести оценщику',
  'The frame is worth more than the art.': 'Рама стоит дороже картины.',
  'It is a lost original!': 'Это пропавший оригинал!',
  'Hang it up': 'Повесить на стену',
  'It makes the room warmer.': 'В комнате стало уютнее.',
  'The shelter needs hands': 'Приюту нужны руки',
  'Forty dogs, two volunteers.': 'Сорок собак, два волонтёра.',
  'Spend your weekends there': 'Ездить туда по выходным',
  'You come home covered in fur and very happy.':
      'Ты возвращаешься весь в шерсти и очень счастливый.',
  'Donate': 'Дать денег',
  'They named a puppy after you.': 'В твою честь назвали щенка.',
  'Not now': 'Не сейчас',
  'Maybe next time.': 'Может, в другой раз.',
  'Class reunion': 'Встреча одноклассников',
  'Everyone will ask what you do now.':
      'Все будут спрашивать, чем ты теперь занимаешься.',
  'Go and be honest': 'Пойти и не врать',
  'Nobody cares about jobs. You dance until two.':
      'На работу всем плевать. Вы танцуете до двух ночи.',
  'You meet someone who needs exactly what you do.':
      'Ты встречаешь того, кому нужно именно то, что ты умеешь.',
  'Skip it': 'Не ходить',
  'You look at the photos online and go to bed early.':
      'Ты смотришь фото в сети и рано ложишься спать.',
  'Storm damage': 'После бури',
  'Half a tree is in your living room.': 'У тебя в гостиной полдерева.',
  'Repair it properly': 'Починить как следует',
  'New windows. It is even cozier now.':
      'Новые окна. Стало даже уютнее, чем было.',
  'Tape and hope': 'Скотч и надежда',
  'It holds! Mostly.': 'Держится! В основном.',
  'It does not hold.': 'Не держится.',

  // Love.
  'The woman at the coffee shop': 'Девушка в кофейне',
  'She reaches for the same cup as you, and you both laugh.':
      'Вы тянетесь к одному и тому же стакану и оба смеётесь.',
  'Ask her out': 'Позвать на свидание',
  'She says yes. One coffee becomes a hundred.':
      'Она согласна. За первой чашкой кофе будет ещё сотня.',
  'No spark, but a nice evening.':
      'Искра не проскочила, но вечер вышел приятный.',
  'Smile and go back to work': 'Улыбнуться и вернуться к работе',
  'You think about her for a week.': 'Ты думаешь о ней ещё неделю.',
  'Her dog likes you': 'Ты нравишься её собаке',
  'A golden retriever runs off with your sandwich. She runs after the dog.':
      'Ретривер убегает с твоим бутербродом. Она бежит за ретривером.',
  'Share what is left': 'Поделиться остатками',
  'You share the sandwich, then dinner, then everything.':
      'Вы делите бутерброд, потом ужин, а потом и всё остальное.',
  'The dog was the friendly one.': 'Дружелюбной оказалась только собака.',
  'Buy a new sandwich': 'Купить новый бутерброд',
  'It tastes a little lonely.': 'На вкус немного одиноко.',
  'The last train home': 'Последняя электричка',
  'It is late, the train is empty, and she is reading your favorite book.':
      'Поздно, вагон пуст, а она читает твою любимую книгу.',
  'Ask how she likes it': 'Спросить, нравится ли ей',
  'You both miss your stop.': 'Вы оба проехали свою станцию.',
  'She hates it. She has a point.':
      'Она её терпеть не может. И в чём-то права.',
  'Look out of the window': 'Смотреть в окно',
  'She gets off one stop before yours.': 'Она выходит за станцию до твоей.',
  'Wrong number': 'Не тот номер',
  'Your upstairs neighbor writes: "I made too much lasagna, come up!" It was '
          'meant for her sister.':
      'Соседка сверху пишет: «Наготовила кучу лазаньи, поднимайся!» Это '
      'предназначалось её сестре.',
  'Write back: I like lasagna': 'Ответить: «Люблю лазанью»',
  'It is very good lasagna. So is she.': 'Лазанья замечательная. Соседка тоже.',
  'Her sister got there first.': 'Сестра успела раньше.',
  'Tell her it is a wrong number': 'Сказать, что она ошиблась номером',
  'You eat noodles and think of lasagna.': 'Ты ешь лапшу и думаешь о лазанье.',
  'Two left feet': 'Две левые ноги',
  'Your friends signed you up for a dance class. She has nobody to dance with.':
      'Друзья записали тебя на танцы. Ей не с кем танцевать.',
  'Take her hand': 'Взять её за руку',
  'You step on her feet all evening. She comes back next week.':
      'Ты весь вечер наступаешь ей на ноги. Через неделю она приходит снова.',
  'You learn two steps and one name.': 'Ты выучил два движения и одно имя.',
  'Watch from the bar': 'Смотреть от бара',
  'Everyone else is having fun.': 'Всем остальным весело.',
  'Shall we get married?': 'Поженимся?',
  'She says you asked first. You remember it differently.':
      'Она говорит, что первым спросил ты. Ты помнишь это иначе.',
  'A big wedding': 'Большая свадьба',
  'Two hundred guests and one lost shoe.':
      'Двести гостей и одна потерянная туфля.',
  'Just us and two friends': 'Только мы и двое друзей',
  'Small, sunny and perfect.': 'Тихо, солнечно и идеально.',
  'We are fine as we are': 'Нам и так хорошо',
  'She takes your hand. That is enough.':
      'Она берёт тебя за руку. Этого достаточно.',
  'You work too much': 'Ты слишком много работаешь',
  'She ate dinner without you again.': 'Она опять ужинала без тебя.',
  'Plan a weekend for two': 'Устроить выходные вдвоём',
  'Phones off. You remember why you fell for her.':
      'Телефоны выключены. Ты вспоминаешь, за что её полюбил.',
  'Promise to do better': 'Пообещать исправиться',
  'You mean it, and she can tell.': 'Ты говоришь искренне, и она это видит.',
  'She has heard that before.': 'Это она уже слышала.',

  // Children.
  'Room for one more?': 'Найдётся место ещё для одного?',
  'The two of you talk about having a child, and the tea goes cold.':
      'Вы говорите о ребёнке, и чай остывает.',
  'Yes!': 'Да!',
  'Ten tiny fingers. Nothing is the same.':
      'Десять крошечных пальчиков. По-старому уже не будет.',
  'She smiles and makes fresh tea.': 'Она улыбается и заваривает новый чай.',
  'One more?': 'Ещё один?',
  'It is loud at home. The two of you wonder if it should get louder.':
      'Дома шумно. Вы думаете, не сделать ли ещё громче.',
  'Ten more tiny fingers. You had almost learned to sleep again.':
      'Ещё десять крошечных пальчиков. А ведь ты почти научился снова спать.',
  'You count the beds. There are enough for now.':
      'Ты пересчитываешь кровати. Пока хватит.',
  'Which school?': 'Какая школа?',
  '{Name} needs a new school. One is around the corner. The other has a '
          'robotics lab.':
      '{Name} идёт в новую школу. Одна за углом. В другой учат собирать '
      'роботов.',
  'The robotics lab': 'Где роботы',
  'A robot now brings you socks.': 'Теперь носки тебе приносит робот.',
  'Around the corner': 'Которая за углом',
  'Friends next door and no traffic.': 'Друзья по соседству, и никаких пробок.',
  'The school play': 'Школьный спектакль',
  '{Name} is Tree Number Two. It clashes with a meeting.':
      '{Name} играет Дерево номер два. В это же время у тебя встреча.',
  'Take the meeting': 'Пойти на встречу',
  'The client signs. The tree looked for you.':
      'Клиент подписал договор. Дерево искало тебя глазами.',
  'One good client feeds the family for months.':
      'Один хороший клиент кормит семью месяцами.',
  'There is only one front row, and your seat was empty.':
      'Первый ряд только один, и твоё место в нём пустовало.',
  'Front row, of course': 'Первый ряд, конечно',
  'The best tree the world has seen.': 'Лучшее дерево в истории театра.',
  'An empty room': 'Пустая комната',
  'The last box is in the car. {Name} waves all the way to the corner.':
      'Последняя коробка в машине. {Name} машет рукой до самого поворота.',
  'Help with the first rent': 'Помочь с арендой на первое время',
  'You remember who helped you when you started.':
      'Ты помнишь, кто помогал в начале тебе.',
  'Wave back': 'Помахать в ответ',
  'One plate fewer at dinner. The phone rings on Sundays.':
      'За ужином на одну тарелку меньше. По воскресеньям звонит телефон.',
  'A very small visitor': 'Очень маленький гость',
  '{Name} puts a baby in your arms. You are a grandfather, and the baby '
          'already has your nose.':
      '{Name} кладёт тебе на руки малыша. Ты дедушка, и нос у малыша уже '
      'твой.',
  'Open a savings account for the baby': 'Открыть малышу вклад',
  'You will get a thank-you in 18 years.': '«Спасибо» скажут через 18 лет.',
  'Build a wooden train': 'Смастерить деревянный паровоз',
  'It falls apart. The baby loves it.': 'Он разваливается. Малыш в восторге.',

  // Later in life.
  'An offer from an old colleague': 'Предложение старого коллеги',
  'He is starting something new and wants you in.':
      'Он начинает новое дело и зовёт тебя.',
  'Put money in': 'Вложить деньги',
  'It takes off.': 'Дело пошло.',
  'It runs out of money by spring.': 'К весне деньги кончились.',
  'Give advice for free': 'Помочь советом',
  'He thanks you in every interview.': 'Он благодарит тебя в каждом интервью.',
  'A journalist calls': 'Звонит журналист',
  'They want to write about "the man behind the money".':
      'Хотят написать о «человеке, который стоит за деньгами».',
  'Tell everything': 'Рассказать всё',
  'Readers love it. Doors open.':
      'Читатели в восторге. Перед тобой открываются двери.',
  'The paper quotes the wrong sentence.':
      'В заголовок попала совсем не та фраза.',
  'No comment': 'Без комментариев',
  'You keep your peace and quiet.': 'Зато тебя никто не трогает.',
  'The doctor frowns': 'Врач хмурится',
  '"We should look at this more closely."': '«Это надо бы проверить получше».',
  'The best clinic there is': 'Лучшая клиника',
  'Caught early. You feel ten years younger.':
      'Успели вовремя. Ты будто помолодел на десять лет.',
  'The usual treatment': 'Обычное лечение',
  'Slow, but it works.': 'Медленно, но помогает.',
  'It will pass': 'Само пройдёт',
  'It goes quiet. You get tired a little sooner.':
      'Вроде затихло. Только устаёшь теперь чуть быстрее.',
  'Someone like you, once': 'Когда-то ты был таким же',
  r'A student with $100 and a big plan asks for ten minutes.':
      r'Студент, у которого $100 и большой план, просит десять минут.',
  'Give him an afternoon': 'Уделить ему полдня',
  'He writes down every word.': 'Он записывает каждое слово.',
  'Give him a check': 'Дать ему денег',
  'He pays you back with interest.': 'Он вернул всё, да ещё и с процентами.',
  'It fails, and he learns a lot.':
      'Ничего не вышло, зато он многому научился.',
  'No time': 'Нет времени',
  'You feel old.': 'Ты чувствуешь себя старым.',
  'The first gray hair': 'Первый седой волос',
  'There it is, right in the middle, waving at you.':
      'Вот он, торчит прямо посередине и машет тебе.',
  'Wear it with pride': 'Носить с гордостью',
  'People start asking for your advice.': 'К тебе начали ходить за советом.',
  'Dye it': 'Закрасить',
  'You look like your own passport photo.': 'Ты похож на своё фото в паспорте.',
  'It comes out slightly purple.': 'Получилось слегка фиолетово.',
  'Back to your old school': 'Снова в школу',
  'Your old teacher asks you to tell the class how you did it.':
      'Твоя учительница просит рассказать классу, как ты всего добился.',
  'Tell them everything': 'Рассказать всё как есть',
  'Thirty hands go up at once. It takes all afternoon.':
      'Сразу тридцать поднятых рук. Ты остаёшься до вечера.',
  'You talk for two hours. One boy asks if you know anyone famous.':
      'Ты говоришь два часа. Один мальчик спрашивает, знаешь ли ты '
      'кого-нибудь известного.',
  'Buy the school new computers': 'Купить школе компьютеры',
  'They put a small sign with your name on the door.':
      'На двери теперь табличка с твоим именем.',
  'Say you are too busy': 'Сказать, что занят',
  'You think about it all evening.': 'Ты думаешь об этом весь вечер.',
  "Your parents' anniversary": 'Годовщина родителей',
  'They paid your first bills. Now it is your turn to surprise them.':
      'Когда-то они платили за тебя. Теперь твоя очередь их удивить.',
  'Send them on a cruise': 'Отправить их в круиз',
  'You get forty photos of the buffet. They have never been happier.':
      'Тебе прислали сорок фото шведского стола. Они счастливы как никогда.',
  'Cook them dinner': 'Приготовить им ужин',
  'Your mother asks for the recipe.': 'Мама просит рецепт.',
  'You order pizza in the end. They love it.':
      'В итоге заказали пиццу. Они в восторге.',
  'A free Saturday': 'Свободная суббота',
  'For the first time in years, there is nothing on the calendar.':
      'Впервые за много лет в календаре пусто.',
  'Try pottery': 'Попробовать гончарное дело',
  'Your bowl leaks. You keep it anyway.':
      'Твоя миска протекает. Но ты её не выбросишь.',
  'Someone wants to buy it!': 'Твою миску хотят купить!',
  'Sleep until noon': 'Спать до обеда',
  'Best plan you had all year.': 'Лучший план за весь год.',
  'Work anyway': 'Всё равно работать',
  'The office is quiet and you get a lot done.':
      'В офисе тихо, и ты успеваешь кучу всего.',
  'You spend it answering one email.': 'Весь день ушёл на одно письмо.',
  'A call from an old rival': 'Звонит старый соперник',
  'He beat you to every deal for years. Now he needs a favor.':
      'Он годами уводил у тебя сделки. Теперь ему нужна помощь.',
  'Help him out': 'Выручить',
  'He pays you back with a big client.': 'В ответ он привёл крупного клиента.',
  'He says thank you, and means it.': 'Он говорит «спасибо», и это искренне.',
  'Let it ring': 'Не брать трубку',
  'It feels great for about an hour.': 'Примерно час тебе очень хорошо.',
  'He calls your competitor instead.': 'Он позвонил твоему конкуренту.',
  'A film about you': 'Фильм о тебе',
  'A crew wants to follow you around for a month.':
      'Съёмочная группа хочет месяц ходить за тобой по пятам.',
  'Let them film': 'Пусть снимают',
  'It wins a prize, and everyone wants to work with you.':
      'Фильм получил приз, и все хотят с тобой работать.',
  'They cut it so you only ever eat lunch.':
      'Его смонтировали так, что ты там только обедаешь.',
  'Say no, politely': 'Вежливо отказаться',
  'They film your rival. He is terrible at it.':
      'Сняли твоего соперника. Смотреть невозможно.',
  'Lot 42': 'Лот 42',
  'The painting is ugly, but the room is bidding like crazy.':
      'Картина уродливая, но зал торгуется как безумный.',
  'Bid': 'Торговаться',
  'It turns out to be a lost masterpiece!': 'Оказалось, это потерянный шедевр!',
  'It is a very good copy. It hangs in the bathroom.':
      'Это очень хорошая копия. Она висит в туалете.',
  'Keep your hand down': 'Не поднимать руку',
  'You scratch your nose. Nobody notices.': 'Ты почесал нос. Никто не заметил.',
  'A statue of you': 'Памятник тебе',
  'Your hometown wants to put you in the main square, in bronze.':
      'Родной город хочет поставить тебя на главной площади. В бронзе.',
  'Agree': 'Согласиться',
  'The pigeons approve too.': 'Голуби тоже за.',
  'It looks nothing like you. You love it.':
      'Совсем на тебя не похож. Тебе нравится.',
  'Ask for a playground instead': 'Попросить лучше детскую площадку',
  'You hear the laughter from two streets away.': 'Смех слышно за две улицы.',
  'A letter from yourself': 'Письмо от себя',
  'You wrote it at 18 and hid it in a book. "Did we make it?"':
      'Ты написал его в 18 и спрятал в книгу. «Ну что, у нас получилось?»',
  'Write back': 'Ответить',
  '"Better than that. Buy comfortable shoes."':
      '«Даже лучше. Купи удобные ботинки».',
  'Put it back in the book': 'Положить обратно в книгу',
  'Some answers can wait.': 'Некоторые ответы подождут.',

  // War: your side started it.
  'The letter': 'Повестка',
  'Be at the station at 7 tomorrow. If you hide, they will find you. Half of '
          'the men on that train will never come home.':
      'Завтра в 7 утра быть на вокзале. Спрячешься - найдут. Половина тех, '
      'кто сядет в этот поезд, домой не вернётся.',
  'You have no choice': 'Выбора нет',
  'You come home months later. You do not talk about it.':
      'Через полгода ты возвращаешься. И никому об этом опыте не '
      'рассказываешь.',
  'The letter to your parents is very short.':
      'Родители получили очень короткое письмо.',
  'Four hundred comments': 'Четыреста комментариев',
  'You posted a photo of your lunch. They write about the war.':
      'Ты выложил фото обеда. Тебе пишут про войну.',
  'Read all of them': 'Прочитать все',
  'Some of them are right. That is the worst part.':
      'Некоторые из них правы. Это хуже всего.',
  'One stranger writes: "Take care of yourself."':
      'Один незнакомец пишет: «Береги себя».',
  'Delete the app': 'Удалить приложение',
  'Quiet at last. Also lonely.': 'Наконец-то тихо. И одиноко.',
  'A client abroad hesitates': 'Клиентка за границей сомневается',
  '"It is not about you," she says. "But the payment system..."':
      '«Дело не в вас, - говорит она. - Но платежи...»',
  'Find a way around, for a fee': 'Найти обходной путь, за комиссию',
  'It takes three banks and a cousin.':
      'Понадобились три банка и двоюродный брат.',
  'The transfer is lost between two banks.':
      'Перевод потерялся между двумя банками.',
  'Let the client go': 'Отпустить клиентку',
  'She sends you a kind letter.': 'Она прислала тебе доброе письмо.',
  'A friend is leaving': 'Друг уезжает',
  'One suitcase, a one-way ticket. "Come with me when you can."':
      'Один чемодан, билет в один конец. «Приезжай, когда сможешь».',
  'Help with the ticket': 'Помочь с билетом',
  'A photo arrives: a small room, a big sky.':
      'Приходит фото: маленькая комната, большое небо.',
  'Say goodbye at the station': 'Проводить на вокзале',
  'You wave long after the train is gone.':
      'Поезда давно нет, а ты всё машешь.',

  // Under attack.
  'Dark again': 'Снова темно',
  'The lights go out at six. A shop still has one generator.':
      'В шесть гаснет свет. В магазине остался один генератор.',
  'Buy the generator': 'Купить генератор',
  'It roars like a tractor. Your team and businesses run all day.':
      'Ревёт как трактор. Зато команда и бизнесы работают весь день.',
  'Light a candle': 'Зажечь свечу',
  'You work until the wax runs out.': 'Ты работаешь, пока не догорит воск.',
  'The neighbors bring soup and a guitar.': 'Соседи приносят суп и гитару.',
  'The siren': 'Сирена',
  'Third time tonight. The cellar is cold.':
      'Третий раз за ночь. В подвале холодно.',
  'Go down to the cellar': 'Спуститься в подвал',
  'Everyone is there, even the cat.': 'Там все, даже кот.',
  'Stay in bed': 'Остаться в кровати',
  'Nothing happens. This time.': 'Ничего не случилось. На этот раз.',
  'The windows are gone. You are lucky.': 'Окон больше нет. Тебе повезло.',
  'A box from strangers': 'Посылка от незнакомцев',
  'Tea, batteries, and a drawing by a child you will never meet.':
      'Чай, батарейки и рисунок ребёнка, которого ты никогда не увидишь.',
  'Keep it': 'Оставить себе',
  'The drawing goes on the fridge.': 'Рисунок висит на холодильнике.',
  'Pass it on to the family downstairs': 'Отдать семье снизу',
  'They keep the tea and give you the drawing.':
      'Чай они взяли, а рисунок отдали тебе.',

  // Other hard times.
  'A job offer': 'Предложение о работе',
  'Less than you had, and a longer way to work. But it is a job.':
      'Платят меньше, ехать дольше. Но это работа.',
  'Take it': 'Согласиться',
  'You have a desk again. Someone even says good morning.':
      'У тебя снова есть стол. С тобой даже здороваются по утрам.',
  'Ask for more': 'Попросить больше',
  'They say yes, with a bonus for signing.':
      'Они согласны, да ещё и премия за выход.',
  '"We went with someone else." Back to waiting.':
      '«Мы выбрали другого кандидата». Ждём дальше.',
  'Music from the balconies': 'Музыка с балконов',
  'Someone plays a trumpet. Badly, and with great courage.':
      'Кто-то играет на трубе. Плохо, но очень смело.',
  'Join in with a pan': 'Подыграть на кастрюле',
  'The whole street claps for each other.': 'Вся улица аплодирует друг другу.',
  'Close the window, you have a call': 'Закрыть окно, у тебя созвон',
  'Your boss hears the trumpet anyway.': 'Босс всё равно слышит трубу.',
  'You cannot smell the coffee': 'Кофе не пахнет',
  'The test says what you already know.': 'Тест показал то, что ты уже понял.',
  'Stay in bed for two weeks': 'Отлежаться две недели',
  'Slow days, soup, old movies. You recover.':
      'Медленные дни, суп, старые фильмы. Ты выздоровел.',
  'Work through it': 'Работать и так',
  'You cough through every call.': 'Ты кашляешь на каждом созвоне.',
  'The price changed while you stood in line':
      'Пока ты стоял в очереди, цена выросла',
  'The man in front of you is paying for bread with a brick of cash.':
      'Мужчина перед тобой платит за хлеб пачкой денег толщиной с кирпич.',
  'Stock up on everything': 'Закупиться впрок',
  'A month later it is worth double. You sell some.':
      'Через месяц всё стоит вдвое дороже. Часть ты продал.',
  'The freezer breaks. You eat ice cream for three days, and then '
          'nobody wants ice cream.':
      'Морозилка ломается. Три дня ты ешь мороженое, а потом видеть его '
      'не можешь.',
  'Buy just the bread': 'Купить только хлеб',
  'It is good bread. It should be.': 'Хлеб хороший. За такие-то деньги.',
  'The machine made a mistake': 'Машина ошиблась',
  'It sent 9,000 customers a love letter. They need a human.':
      'Она отправила 9000 клиентов любовное письмо. Нужен человек.',
  'Fix it, for triple pay': 'Исправить за тройную оплату',
  'You keep the best letter.': 'Лучшее письмо ты оставил себе.',
  'Enjoy the moment': 'Насладиться моментом',
  'You make popcorn.': 'Ты делаешь попкорн.',
  'Your heart skips': 'Сердце сбилось',
  'Only for a second. You sit down on the stairs.':
      'Всего на секунду. Ты садишься на ступеньки.',
  'See the specialist': 'Пойти к специалисту',
  'New pills, new hope.': 'Новые таблетки, новая надежда.',
  'Rest for a while': 'Передохнуть',
  'You watch the clouds and feel better.':
      'Ты смотришь на облака, и тебе легче.',
};
