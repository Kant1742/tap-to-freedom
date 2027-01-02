import '../tr.dart';

/// The screens of a life: money, events, family, jobs and its end. See [tr].
const Map<String, String> russianScreens = {
  'It\'s a girl!': 'Это девочка!',
  'It\'s a boy!': 'Это мальчик!',
  'Name your {son}': '{girl|Назови сына|Назови дочь}',
  'Hello, little one!': 'Привет, кроха!',
  'What is the name of your {son}?':
      '{girl|Как зовут твоего сына|Как зовут твою дочь}?',
  'This is {his} name': '{girl|Его|Её} так и зовут',
  'Another name': 'Другое имя',
  'Oh, what do I say?': 'Ого, что же ответить?',
  'What happens to me now?': 'Что теперь со мной будет?',
  'Oh no. What now?': 'О нет. И что теперь?',
  'Hmm, what to do?': 'Хм, что же делать?',
  'So that is how it went.': 'Вот как всё вышло.',
  'That did not go well.': 'Вышло так себе.',
  'That went well!': 'Отлично вышло!',
  'Time is up: {answer}': 'Время вышло: {answer}',
  'This may come back one day': 'Однажды это может напомнить о себе',
  'Kids talk to each other.': 'Дети всё друг другу рассказывают.',
  'Go on': 'Дальше',
  'Why it was right': 'Почему это правильно',
  'Why it was wrong': 'Почему это ошибка',
  'Time to decide: ': 'На решение: ',
  '{amount}/day': '{amount}/день',
  'He offers': 'Он предлагает',
  'Per tap for {days} days': 'За тап на {days} {days|день|дня|дней}',
  'Closer to you': 'Ближе к тебе',
  'A little hurt': 'Лёгкая обида',
  'Hurt': 'Обида',
  'Deeply hurt': 'Глубокая обида',
  ' and ': ' и ',
  'The other kids': 'Остальные дети',
  'You retired': 'Ты ушёл на покой',
  'You worked long enough. Now others can.':
      'Ты своё отработал. Теперь пусть другие.',
  'You are free': 'Ты свободен',
  'You retired on your own terms.': 'Ты ушёл на покой на своих условиях.',
  'You went to prison': 'Ты сел в тюрьму',
  'Out of time': 'Время вышло',
  'You did not reach your goal before age {age}.':
      'Тебе {age}, а цель так и не достигнута.',
  'Your life has ended': 'Твоя жизнь закончилась',
  'You did not come back from the front.': 'Ты не вернулся с фронта.',
  'Your health ran out.': 'Здоровье кончилось.',
  'Scenario': 'Сценарий',
  'Not reached': 'Не достигнута',
  'Earned by working': 'Заработано трудом',
  '{count} of {total}': '{count} из {total}',
  'Summary': 'Итоги',
  'Experience from this life': 'Опыт этой жизни',
  'Experience adds up from life to life, up to {bonus} at the start.':
      'Опыт копится из жизни в жизнь. На старте он даёт '
      'максимум {bonus}.',
  '{reason} Swipe to see how this life went.':
      '{reason} Листай, чтобы увидеть, как прошла эта жизнь.',
  'Your next life starts with {bonus}.':
      'Следующая жизнь начнётся с бонусом: {bonus}.',
  'Back other people\'s ideas': 'Вкладывайся в чужие идеи',
  '+{amount} a day': '+{amount} в день',
  '{change} happiness a month': '{change} к счастью в месяц',
  'Hired': 'В команде',
  'Yours': 'Твоё',
  'Later': 'Позже',
  'Earns every day without using your energy, and more as you earn '
          'more per tap. Stops when you have not worked for {days} days.':
      'Зарабатывает каждый день и не тратит твою энергию. Чем больше ты '
      'получаешь за тап, тем больше приносит. Встаёт, если ты не работаешь '
      '{days} {days|день|дня|дней}.',
  'Brings money every day, whether you work or not. The price and the '
          'income follow inflation.':
      'Приносит деньги каждый день, работаешь ты или нет. Цена и доход '
      'растут вместе с инфляцией.',
  'Makes every day of your life a bit better.':
      'Делает каждый день твоей жизни чуть лучше.',
  'Effect': 'Эффект',
  'Sells for': 'Можно продать за',
  'Opens with: {name}.': 'Откроется после: {name}.',
  'Your rival owns it now and asks for much more.':
      'Теперь это у твоего конкурента, и он просит намного больше.',
  'Sell "{name}" first.': 'Сначала продай «{name}».',
  'Your project': 'Твой проект',
  '{taps} {taps|tap|taps} to go · {days} {days|day|days} left':
      'Ещё {taps} {taps|тап|тапа|тапов} · {days} {days|день|дня|дней}',
  '{taps} taps in {days} days · +{pay}':
      '{taps} {taps|тап|тапа|тапов} за {days} {days|день|дня|дней} · +{pay}',
  'Start': 'Начать',
  '{risk} deal · {stake}': '{risk} сделка · {stake}',
  'You will know in {days} {days|day|days}':
      'Узнаешь через {days} {days|день|дня|дней}',
  '{risk} deal · {percent}% to win': '{risk} сделка · шанс {percent}%',
  'Pays {win}x, or {loss} · {about}': 'Вернётся {win}x или {loss} · {about}',
  'nothing': 'ничего',
  'Retire': 'На покой',
  'You made it. Stop any time': 'Получилось! Уходи, когда захочешь',
  'You worked long enough. Stop any time':
      'Ты своё отработал. Уходи, когда захочешь',
  'You are free. Opens at age {age}': 'Ты свободен. Откроется в {age}',
  'From {age} if passive income covers your costs':
      'С {age}, если пассивный доход покрывает расходы',
  'Age {age}': 'Возраст: {age}',
  'Retire now?': 'Уйти на покой?',
  'This life ends here, on your own terms, with everything you '
          'learned. Your next life starts with {bonus}.':
      'Эта жизнь закончится здесь, на твоих условиях. Весь опыт останется '
      'с тобой. Следующая начнётся с бонусом: {bonus}.',
  'Keep working': 'Ещё поработаю',
  'Your kids': 'Твои дети',
  'Have a child': 'Завести ребёнка',
  'Have another child': 'Завести ещё одного ребёнка',
  'You need to meet someone first': 'Сначала нужно кого-то встретить',
  'Between ages {from} and {to}': 'Можно с {from} до {to} лет',
  'Something else waits for your answer': 'Сначала ответь на другое событие',
  'When {name} is a year old': 'Когда {name} отметит первый день рождения',
  'Talk': 'Обсудить',
  'Age {from}': 'С {from} лет',
  'Single': 'Ты один',
  'Close to you': 'Вы близки',
  'Resents you': 'Держит обиду',
  'Wants no contact': 'Не хочет общаться',
  'At home': 'Дома',
  'Moved out': 'Живёт отдельно',
  'newborn': 'младенец',
  'age {age}': '{age} {age|год|года|лет}',
  'How they work': 'Как это работает',
  'Each tap costs some': 'Тратится на каждый тап',
  'Changes your pay per tap': 'Влияет на плату за тап',
  'At zero, life is over': 'На нуле жизнь закончится',
  'energy refill {change}%': 'восстановление энергии {change}%',
  'health falls {percent}% faster': 'здоровье падает на {percent}% быстрее',
  'Switch': 'Выбрать',
  '{cost} a day, {effects}': '{cost} в день, {effects}',
  '{cost}/day': '{cost}/день',
  '{change}/mo': '{change}/мес',
  '{percent}% faster loss': 'на {percent}% быстрее',
  'Cost': 'Цена',
  '{cost} a day': '{cost} в день',
  'Effects': 'Эффект',
  'Costs rise with inflation and your lifestyle. You can switch at any '
          'time.':
      'Цены растут вместе с инфляцией и твоими привычками. Поменять можно '
      'в любой момент.',
  'Not possible now: {name}.': 'Сейчас нельзя: {name}.',
  'Opens at {name}.': 'Откроется: {name}.',
  'Switch to this': 'Выбрать это',
  '{danger} in {days} {days|day|days}':
      '{danger} через {days} {days|день|дня|дней}',
  'In debt: prison': 'Долг: тюрьма',
  'Forced sale': 'Продажа за долги',
  'In debt: work to pay it off': 'Ты в долгах: работай, чтобы расплатиться',
  'Age {age} · Day {day}': 'Возраст: {age} · День {day}',
  'Per tap': 'За тап',
  'Income / day': 'Доход / день',
  'Free: {days} {days|day|days} left':
      'Бесплатно: ещё {days} {days|день|дня|дней}',
  'Half paid: {days} d left': 'За полцены: ещё {days} дн.',
  'Spending / day': 'Расходы / день',
  'Result without working': 'Итог без работы',
  '{amount} / day': '{amount} / день',
  'Your team stopped. Tap to work': 'Команда встала. Тапай, чтобы работать',
  'Tap anywhere to work': 'Тапай где угодно, чтобы работать',
  'Promoted to {role}!': 'Повышение! Теперь ты {role}!',
  '{name}: done!': '{name}: готово!',
  '{name}: no bonus.': '{name}: без бонуса.',
  'Your deal failed.': 'Сделка прогорела.',
  'Your deal paid off!': 'Сделка окупилась!',
  '{title}: time is up': '{title}: время вышло',
  'The purchase could not be started. Please try again.':
      'Не получилось начать покупку. Попробуй ещё раз.',
  'Purchases restored.': 'Покупки восстановлены.',
  'Could not restore purchases.': 'Не получилось восстановить покупки.',
  'Thank you! {title} added.': 'Спасибо! Добавлено: {title}.',
  'The purchase did not go through.': 'Покупка не прошла.',
  'Watch the ad to the end to get the reward.':
      'Досмотри рекламу до конца, чтобы получить награду.',
  'No ad right now. Please try again in a minute.':
      'Сейчас рекламы нет. Попробуй через минуту.',
  'The ad could not be shown. Please try again.':
      'Не получилось показать рекламу. Попробуй ещё раз.',
  'Dreams come true': 'Сбывшиеся мечты',
  'Family': 'Семья',
  'Retired': 'На покое',
  'Goal reached': 'Цель достигнута',
};
