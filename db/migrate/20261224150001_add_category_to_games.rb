# Which questions a game uses. Empty means every category except the test one.
class AddCategoryToGames < ActiveRecord::Migration[7.1]
  def change
    add_column :games, :category, :string
  end
end
