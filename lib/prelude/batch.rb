module Prelude
  class Batch
    def initialize(&definition)
      @definition = definition
    end

    def call(inputs, *args)
      raise NotImplementedError, 'Provide a block or implement #call' unless @definition

      @definition.call(inputs, *args)
    end
  end
end
