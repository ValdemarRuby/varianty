# Банк питань для гри «Варіанти» (тип «брехня»).
# Кожне питання має реальну правильну відповідь; гравці вигадують свої.
# Прибираємо старі глобальні питання й завантажуємо заново (ідемпотентно).

puts "Seeding questions..."

QUESTIONS = [
  # --- Різдвяні / новорічні ---
  { prompt: "Що традиційно кладуть під скатертину на різдвяний стіл в Україні?", correct_answer: "Сіно", category: "christmas" },
  { prompt: "Скільки страв за традицією має бути на Святвечір?", correct_answer: "Дванадцять", category: "christmas" },
  { prompt: "Як називається головна різдвяна страва з пшениці, маку та меду?", correct_answer: "Кутя", category: "christmas" },
  { prompt: "Яку пісню співають колядники, заходячи до хати?", correct_answer: "Колядку", category: "christmas" },
  { prompt: "Що символізує різдвяний «дідух» зі снопа збіжжя?", correct_answer: "Дух предків і добробут роду", category: "christmas" },
  { prompt: "У якій країні з'явилася традиція ставити різдвяну ялинку?", correct_answer: "Німеччина", category: "christmas" },
  { prompt: "Як звати супутника Святого Миколая, що лякає неслухняних дітей у деяких країнах?", correct_answer: "Крампус", category: "christmas" },
  { prompt: "Якого кольору був одяг Санта-Клауса до того, як його зробили червоним?", correct_answer: "Зелений", category: "christmas" },
  { prompt: "Яка рослина, за традицією, дає право поцілувати того, хто під нею стоїть?", correct_answer: "Омела", category: "christmas" },
  { prompt: "Скільки оленів (разом із Рудольфом) везуть сани Санти?", correct_answer: "Дев'ять", category: "christmas" },

  # --- Каверзні факти ---
  { prompt: "Скільки сердець у восьминога?", correct_answer: "Три", category: "general" },
  { prompt: "Яка єдина тварина, що не може стрибати?", correct_answer: "Слон", category: "general" },
  { prompt: "Яку назву має страх перед довгими словами?", correct_answer: "Гіпопотомонстросесквіпедаліофобія", category: "general" },
  { prompt: "Скільки часу летить світло від Сонця до Землі?", correct_answer: "Близько 8 хвилин", category: "general" },
  { prompt: "Який орган людини єдиний здатний повністю відновлюватися?", correct_answer: "Печінка", category: "general" },
  { prompt: "Як називається точка, протилежна зеніту?", correct_answer: "Надир", category: "general" },
  { prompt: "Яка планета Сонячної системи обертається «на боці»?", correct_answer: "Уран", category: "general" },
  { prompt: "Скільки кісток у тілі новонародженої дитини?", correct_answer: "Близько 300", category: "general" },
  { prompt: "Що таке «мондеґрін»?", correct_answer: "Неправильно почуте слово в пісні", category: "general" },
  { prompt: "Яка найменша кістка в тілі людини?", correct_answer: "Стремінце (у вусі)", category: "general" },
  { prompt: "Як називають групу ворон?", correct_answer: "Вбивство (a murder)", category: "general" },
  { prompt: "Скільки серця б'ється у синього кита за хвилину в стані спокою?", correct_answer: "Близько 8–10 ударів", category: "general" },
  { prompt: "Яка речовина робить кров омарів блакитною?", correct_answer: "Гемоціанін (мідь)", category: "general" },
  { prompt: "Як називається найдовша кістка в тілі людини?", correct_answer: "Стегнова", category: "general" },

  # --- Слова та значення (діалектизми, рідковживані) ---
  { prompt: "Що означає діалектне слово «ґазда»?", correct_answer: "Господар", category: "words" },
  { prompt: "Що таке «ровер» у західних діалектах української?", correct_answer: "Велосипед", category: "words" },
  { prompt: "Що означає слово «кобіта»?", correct_answer: "Жінка", category: "words" },
  { prompt: "Що таке «бараболя» на Галичині?", correct_answer: "Картопля", category: "words" },
  { prompt: "Що означає «файний»?", correct_answer: "Гарний, хороший", category: "words" },
  { prompt: "Що означає діалектне слово «когут»?", correct_answer: "Півень", category: "words" },
  { prompt: "Що означає слово «потя» (діал.)?", correct_answer: "Пташка", category: "words" },
  { prompt: "Що таке «бульба» у народній мові?", correct_answer: "Картопля", category: "words" },

  # --- Історія та світ ---
  { prompt: "Як називалася грошова одиниця Київської Русі?", correct_answer: "Гривня", category: "general" },
  { prompt: "Скільки днів тривала найкоротша війна в історії (Англо-занзібарська)?", correct_answer: "Близько 38 хвилин", category: "general" },
  { prompt: "У якому місті винайшли напій «кава по-віденськи»?", correct_answer: "Відень", category: "general" },
  { prompt: "Яка країна подарувала США Статую Свободи?", correct_answer: "Франція", category: "general" },
  { prompt: "Як називається бойовий клич запорозьких козаків?", correct_answer: "Слава!", category: "general" },
]

Question.global.delete_all

QUESTIONS.each do |q|
  Question.create!(prompt: q[:prompt], correct_answer: q[:correct_answer], category: q[:category], game_id: nil)
end

puts "Seeded #{Question.global.count} global questions."
