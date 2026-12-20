class CreateAccountCancellations < ActiveRecord::Migration[8.2]
  def change
    create_table :account_cancellations do |t|
      t.references :account, null: false, foreign_key: true, index: { unique: true }
      t.references :initiated_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end
  end
end
