# Банк питань для гри «Варіанти» (тип «брехня»).
# Кожне питання має реальну правильну відповідь; гравці вигадують свої.
# Неправильна відповідь теж є серед варіантів: хто її вибере, отримає −1 бал.

puts "Seeding questions..."

QUESTIONS = [
  # --- Різдвяні / новорічні ---
  { prompt: "Що традиційно кладуть під скатертину на різдвяний стіл в Україні?", correct_answer: "Сіно", wrong_answer: "Ялинові гілки", category: "christmas" },
  { prompt: "Скільки страв за традицією має бути на Святвечір?", correct_answer: "Дванадцять", wrong_answer: "Дев'ять", category: "christmas" },
  { prompt: "Як називається головна різдвяна страва з пшениці, маку та меду?", correct_answer: "Кутя", wrong_answer: "Узвар", category: "christmas" },
  { prompt: "Яку пісню співають колядники, заходячи до хати?", correct_answer: "Колядку", wrong_answer: "Щедрівку", category: "christmas" },
  { prompt: "Що символізує різдвяний «дідух» зі снопа збіжжя?", correct_answer: "Дух предків і добробут роду", wrong_answer: "Кінець старого року", category: "christmas" },
  { prompt: "У якій країні з'явилася традиція ставити різдвяну ялинку?", correct_answer: "Німеччина", wrong_answer: "Фінляндія", category: "christmas" },
  { prompt: "Як звати супутника Святого Миколая, що лякає неслухняних дітей у деяких країнах?", correct_answer: "Крампус", wrong_answer: "Перхта", category: "christmas" },
  { prompt: "Якого кольору був одяг Санта-Клауса до того, як його зробили червоним?", correct_answer: "Зелений", wrong_answer: "Синій", category: "christmas" },
  { prompt: "Яка рослина, за традицією, дає право поцілувати того, хто під нею стоїть?", correct_answer: "Омела", wrong_answer: "Гостролист", category: "christmas" },
  { prompt: "Скільки оленів (разом із Рудольфом) везуть сани Санти?", correct_answer: "Дев'ять", wrong_answer: "Вісім", category: "christmas" },

  # --- Каверзні факти ---
  { prompt: "Скільки сердець у восьминога?", correct_answer: "Три", wrong_answer: "Два", category: "general" },
  { prompt: "Яка єдина тварина, що не може стрибати?", correct_answer: "Слон", wrong_answer: "Бегемот", category: "general" },
  { prompt: "Яку назву має страх перед довгими словами?", correct_answer: "Гіпопотомонстросесквіпедаліофобія", wrong_answer: "Логофобія", category: "general" },
  { prompt: "Скільки часу летить світло від Сонця до Землі?", correct_answer: "Близько 8 хвилин", wrong_answer: "Близько 1 секунди", category: "general" },
  { prompt: "Який орган людини єдиний здатний повністю відновлюватися?", correct_answer: "Печінка", wrong_answer: "Нирка", category: "general" },
  { prompt: "Як називається точка, протилежна зеніту?", correct_answer: "Надир", wrong_answer: "Азимут", category: "general" },
  { prompt: "Яка планета Сонячної системи обертається «на боці»?", correct_answer: "Уран", wrong_answer: "Нептун", category: "general" },
  { prompt: "Скільки кісток у тілі новонародженої дитини?", correct_answer: "Близько 300", wrong_answer: "206", category: "general" },
  { prompt: "Що таке «мондеґрін»?", correct_answer: "Неправильно почуте слово в пісні", wrong_answer: "Вигадане слово без значення", category: "general" },
  { prompt: "Яка найменша кістка в тілі людини?", correct_answer: "Стремінце (у вусі)", wrong_answer: "Ковадло", category: "general" },
  { prompt: "Як називають групу ворон?", correct_answer: "Вбивство (a murder)", wrong_answer: "Рада", category: "general" },
  { prompt: "Скільки серця б'ється у синього кита за хвилину в стані спокою?", correct_answer: "Близько 8–10 ударів", wrong_answer: "Близько 60 ударів", category: "general" },
  { prompt: "Яка речовина робить кров омарів блакитною?", correct_answer: "Гемоціанін (мідь)", wrong_answer: "Гемоглобін", category: "general" },
  { prompt: "Як називається найдовша кістка в тілі людини?", correct_answer: "Стегнова", wrong_answer: "Плечова", category: "general" },

  # --- Слова та значення (діалектизми, рідковживані) ---
  { prompt: "Що означає діалектне слово «ґазда»?", correct_answer: "Господар", wrong_answer: "Пастух", category: "general" },
  { prompt: "Що таке «ровер» у західних діалектах української?", correct_answer: "Велосипед", wrong_answer: "Трактор", category: "general" },
  { prompt: "Що означає слово «кобіта»?", correct_answer: "Жінка", wrong_answer: "Коза", category: "general" },
  { prompt: "Що таке «бараболя» на Галичині?", correct_answer: "Картопля", wrong_answer: "Буряк", category: "general" },
  { prompt: "Що означає «файний»?", correct_answer: "Гарний, хороший", wrong_answer: "Дивний", category: "general" },
  { prompt: "Що означає діалектне слово «когут»?", correct_answer: "Півень", wrong_answer: "Індик", category: "general" },
  { prompt: "Що означає слово «потя» (діал.)?", correct_answer: "Пташка", wrong_answer: "Кошеня", category: "general" },
  { prompt: "Що таке «бульба» у народній мові?", correct_answer: "Картопля", wrong_answer: "Цибуля", category: "general" },

  # --- Історія та світ ---
  { prompt: "Як називалася грошова одиниця Київської Русі?", correct_answer: "Гривня", wrong_answer: "Карбованець", category: "general" },
  { prompt: "Скільки днів тривала найкоротша війна в історії (Англо-занзібарська)?", correct_answer: "Близько 38 хвилин", wrong_answer: "Шість днів", category: "general" },
  { prompt: "У якому місті винайшли напій «кава по-віденськи»?", correct_answer: "Відень", wrong_answer: "Будапешт", category: "general" },
  { prompt: "Яка країна подарувала США Статую Свободи?", correct_answer: "Франція", wrong_answer: "Велика Британія", category: "general" },
  { prompt: "Як називається бойовий клич запорозьких козаків?", correct_answer: "Слава!", wrong_answer: "Гей-гоп!", category: "general" },
]

# Safe to run again: adds missing questions and fills in missing wrong answers.
# Questions already in the bank, including your edits, are left as they are.
QUESTIONS.each do |attrs|
  question = Question.global.find_or_initialize_by(prompt: attrs[:prompt])
  if question.new_record?
    question.update!(attrs)
  elsif question.wrong_answer.blank?
    question.update!(wrong_answer: attrs[:wrong_answer])
  end
end

puts "Global questions: #{Question.global.count}."
