class AddEmailLengthCheckToReaders < ActiveRecord::Migration[8.1]
  # Added NOT VALID, then validated outside a transaction (strong_migrations):
  # checking existing rows doesn't block writes.
  disable_ddl_transaction!

  def change
    add_check_constraint :readers, "char_length(email) BETWEEN 1 AND 255", name: "readers_email_length", validate: false
    validate_check_constraint :readers, name: "readers_email_length"
  end
end
