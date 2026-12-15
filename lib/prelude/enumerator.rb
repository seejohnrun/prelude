module Prelude
  module Enumerator
    def with_prelude
      return to_enum(:with_prelude) unless block_given?

      Prelude.wrap(self)
      each { |o| yield o }
    end
  end
end
