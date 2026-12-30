class LimitPicturesToOnePerUserPerMonth < ActiveRecord::Migration[8.1]
  def up
    if select_value(<<~SQL.squish)
      SELECT 1 FROM pictures
      WHERE user_id IS NOT NULL AND year IS NOT NULL AND month IS NOT NULL
      GROUP BY user_id, year, month
      HAVING COUNT(*) > 1
      LIMIT 1
    SQL
      raise ActiveRecord::MigrationError, 'Resolve duplicate pictures for each user, year and month before migrating.'
    end

    add_index :pictures, [:user_id, :year, :month], unique: true
  end

  def down
    remove_index :pictures, [:user_id, :year, :month]
  end
end
