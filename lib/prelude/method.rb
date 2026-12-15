module Prelude
  class Method
    def initialize(batch: nil, &block)
      raise ArgumentError, 'Expected a block or batch' unless batch || block
      raise ArgumentError, 'Expected a callable batch' unless batch.nil? || batch.respond_to?(:call)

      @batch = batch
      @implementation = batch || block
      @transform = block if batch
    end

    def batch_identity
      @batch || self
    end

    def shared?
      !@batch.nil?
    end

    def input_for(record)
      @transform ? @transform.call(record) : record
    end

    def call(*args)
      @implementation.call(*args)
    end
  end
end
