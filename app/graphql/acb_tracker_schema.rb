# Read-only: there is no mutation type, so the API can't change data.
# ponytail: no depth or complexity limits, because no field loops back to a parent type. Add max_depth if one does.
class AcbTrackerSchema < GraphQL::Schema
  query Types::QueryType
end
