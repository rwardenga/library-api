# Serialize with ActiveSupport JSON, so times are ISO 8601 / RFC 3339
# (e.g. 2026-12-04T10:00:00.000+01:00) like in the rest of Rails.
# The default backend would use Time#to_s.
Alba.backend = :active_support
