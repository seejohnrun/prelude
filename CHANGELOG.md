# Present

N/A

# 0.0.6

- Add `Prelude::Batch` and `define_prelude(..., batch:)` for shared loading across classes.
- Batch inherited declarations together and isolate overrides and unrelated same-named blocks.
- Remove the `with_prelude` type check and `Prelude::Enumerator::TypeMismatch`.

# 0.0.5

- Remove `batch_size` argument (breaking change)
- Move storage of resolved values into instances

# 0.0.4

- Remove the ActiveRecord::Relation patch
