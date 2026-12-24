# Categories are now a fixed list: christmas, new_year, general.
# Anything else (e.g. the old "words") becomes general.
class NormalizeQuestionCategories < ActiveRecord::Migration[7.1]
  def up
    execute <<~SQL
      UPDATE questions SET category = CASE
        WHEN category IN ('christmas', 'Christmas', 'Різдво', 'різдво') THEN 'christmas'
        WHEN category IN ('new_year', 'New Year', 'new year', 'Новий Рік', 'Новий рік', 'новий рік') THEN 'new_year'
        ELSE 'general'
      END
    SQL
    change_column_null :questions, :category, false
  end

  def down
    change_column_null :questions, :category, true
  end
end
