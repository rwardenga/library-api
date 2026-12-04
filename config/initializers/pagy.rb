# Offset pagination for collection endpoints: ?page=2&limit=50.
Pagy::OPTIONS[:limit] = 20        # default page size
Pagy::OPTIONS[:client_limit] = 100 # max page size a client may request with ?limit=
