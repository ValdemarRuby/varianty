namespace :questions do
  desc "Add 5 simple questions in the Тест category, for trying the game out"
  task add_test: :environment do
    [
      ["Яке місто є столицею Австралії?", "Канберра", "Сідней"],
      ["Скільки ніг у павука?", "Вісім", "Шість"],
      ["Який океан найбільший?", "Тихий", "Атлантичний"],
      ["Який колір вийде, якщо змішати синю й жовту фарби?", "Зелений", "Фіолетовий"],
      ["Скільки хвилин у двох годинах?", "120", "100"]
    ].each do |prompt, correct, wrong|
      Question.global.find_or_create_by!(prompt: prompt) do |q|
        q.correct_answer = correct
        q.wrong_answer = wrong
        q.category = "test"
      end
    end
    puts "Питань у категорії «Тест»: #{Question.global.where(category: 'test').count}"
  end
end
