# Readers have no API endpoints: they exist only through these seeds.
# Idempotent, so it is safe to run repeatedly (bin/rails db:seed).

readers = [
  { card_number: "100001", name: "Anna Nowak", email: "anna.nowak@example.com" },
  { card_number: "100002", name: "Piotr Wiśniewski", email: "piotr.wisniewski@example.com" },
  { card_number: "100003", name: "Katarzyna Wójcik", email: "katarzyna.wojcik@example.com" },
  { card_number: "100004", name: "Tomasz Kamiński", email: "tomasz.kaminski@example.com" },
  { card_number: "100005", name: "Magdalena Lewandowska", email: "magdalena.lewandowska@example.com" }
]

books = [
  { serial_number: "000001", title: "Solaris", author: "Stanisław Lem" },
  { serial_number: "000002", title: "The Witcher: The Last Wish", author: "Andrzej Sapkowski" },
  { serial_number: "000003", title: "Quo Vadis", author: "Henryk Sienkiewicz" },
  { serial_number: "000004", title: "Flights", author: "Olga Tokarczuk" },
  { serial_number: "000005", title: "Practical Object-Oriented Design", author: "Sandi Metz" },
  { serial_number: "000006", title: "Eloquent Ruby", author: "Russ Olsen" }
]

ActiveRecord::Base.transaction do
  readers.each { |attributes| Reader.find_or_create_by!(card_number: attributes[:card_number]) { |r| r.assign_attributes(attributes) } }
  books.each { |attributes| Book.find_or_create_by!(serial_number: attributes[:serial_number]) { |b| b.assign_attributes(attributes) } }
end

puts "Seeded #{Reader.count} readers and #{Book.count} books."
