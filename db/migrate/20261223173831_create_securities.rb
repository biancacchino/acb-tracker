class CreateSecurities < ActiveRecord::Migration[8.1]
  def change
    create_table :securities do |t|
      t.string :symbol, null: false
      t.timestamps

      t.index :symbol, unique: true
      t.check_constraint "symbol <> ''", name: "securities_symbol_not_blank"
    end
  end
end
