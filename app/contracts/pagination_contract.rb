# ?page=&limit= of paginated lists. The bounds match config/initializers/pagy.rb.
# Index contracts with filters extend it: Dry::Schema.Params(parent: PaginationContract).
PaginationContract = Dry::Schema.Params do
  optional(:page).filled(:integer, gteq?: 1)
  optional(:limit).filled(:integer, gteq?: 1, lteq?: Pagy::OPTIONS[:client_limit])
end
