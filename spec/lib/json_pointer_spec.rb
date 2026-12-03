RSpec.describe JsonPointer do
  it "joins path tokens" do
    expect(described_class.build([ :book, :title ])).to eq("/book/title")
  end

  it "points at array elements by index" do
    expect(described_class.build([ :tags, 0 ])).to eq("/tags/0")
  end

  it "escapes ~ and / per RFC 6901" do
    expect(described_class.build([ "a/b", "m~n" ])).to eq("/a~1b/m~0n")
  end

  it "points at the whole document for an empty path" do
    expect(described_class.build([])).to eq("")
  end
end
