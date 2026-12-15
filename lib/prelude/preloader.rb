module Prelude
  class Preloader
    def initialize(records)
      @records = records
      @batches = {}
    end

    def fetch(name, *args)
      records_by_batch(name).values.map do |records|
        preload(records, name, args)
      end
    end

    private

    def records_by_batch(name)
      @batches[name] ||= @records.each_with_object({}.compare_by_identity) do |record, groups|
        declaration = record.class.prelude_methods.fetch(name)
        (groups[declaration.batch_identity] ||= []) << record
      end
    end

    def preload(records, name, args)
      method = records.first.class.prelude_methods.fetch(name)
      unless method.shared?
        values = method.call(records, *args)
        records.each { |record| record.set_preloaded_value_for(name, args, values[record]) }
        return values
      end

      inputs = {}.compare_by_identity
      records.each do |record|
        inputs[record] = record.class.prelude_methods.fetch(name).input_for(record)
      end
      values = method.call(inputs.values, *args)
      inputs.each { |record, input| record.set_preloaded_value_for(name, args, values[input]) }
      values
    end
  end
end
