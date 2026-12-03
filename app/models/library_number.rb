# Book serial numbers and library card numbers: exactly six digits, stored as
# strings so leading zeros are kept (e.g. "012345").
module LibraryNumber
  FORMAT = /\A\d{6}\z/
end
