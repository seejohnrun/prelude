require 'spec_helper'

describe Prelude::Batch do
  let(:post) do
    Class.new(Struct.new(:author_id)) { include Prelude::Preloadable }
  end

  let(:comment) do
    Class.new(Struct.new(:user_id)) { include Prelude::Preloadable }
  end

  it 'loads every group with the same arguments on first access' do
    batch = described_class.new { |ids, viewer| ids.index_with { |id| id == viewer } }
    post.define_prelude(:visible, batch: batch, &:author_id)
    comment.define_prelude(:visible) { |records, viewer| records.index_with { |r| r.user_id == viewer } }
    article = post.new(1)
    reply = comment.new(2)

    Prelude.wrap([article, reply])
    expect(article.visible(1)).to be(true)
    expect(reply.preloaded_values.fetch([:visible, [1]])).to be(false)
    expect(reply.visible(2)).to be(true)
    expect(article.preloaded_values.fetch([:visible, [2]])).to be(false)
  end

  it 'requires a declaration on every class before executing any batch' do
    batch = described_class.new { raise 'unexpected fetch' }
    post.define_prelude(:author, batch: batch, &:author_id)
    records = [post.new(1), comment.new(2)]
    Prelude.wrap(records)
    expect { records.first.author }.to raise_error(KeyError)
  end

  it 'still fetches all groups once when invoked directly' do
    batch = described_class.new { |ids| ids.index_with('Alice') }
    post.define_prelude(:author, batch: batch, &:author_id)
    comment.define_prelude(:author, batch: batch, &:user_id)
    other = Class.new(post)
    other.define_prelude(:author) { |records| records.index_with('Bob') }
    records = [post.new(1), comment.new(2), other.new(3)]

    expect(batch).to receive(:call).once.with([1, 2]).and_call_original
    Prelude::Preloader.new(records).fetch(:author)
    expect(records.map(&:author)).to eq(['Alice', 'Alice', 'Bob'])
  end

  it 'batches inherited declarations once and isolates overrides and unrelated methods' do
    calls = []
    post.define_prelude(:author) do |records|
      calls << records.map(&:class)
      records.index_with(&:author_id)
    end
    child = Class.new(post)
    sibling = Class.new(post)
    other = Class.new(post)
    other.define_prelude(:author) do |records|
      calls << records.map(&:class)
      records.index_with('override')
    end
    comment.define_prelude(:author) { |records| records.index_with(&:user_id) }

    records = [post.new(1), child.new(2), comment.new(3), other.new(4), sibling.new(5)]
    Prelude::Preloader.new(records).fetch(:author)

    expect(calls).to eq([[post, child, sibling], [other]])
    expect(records.map(&:author)).to eq([1, 2, 3, 'override', 5])
  end

  it 'passes duplicate inputs across classes and caches each owner and argument separately' do
    calls = []
    batch = described_class.new do |ids, viewer|
      calls << [ids, viewer]
      ids.index_with { |id| [id, viewer] }
    end
    post.define_prelude(:author, batch: batch, &:author_id)
    comment.define_prelude(:author, batch: batch, &:user_id)
    records = [post.new(1), comment.new(2), post.new(1), comment.new(1)]

    Prelude.preload(records, :author, :alice)
    expect(records.map { |r| r.author(:alice) }).to eq([[1, :alice], [2, :alice], [1, :alice], [1, :alice]])
    expect(records.last.author(:bob)).to eq([1, :bob])
    expect(calls.map(&:last)).to eq([:alice, :bob])
    calls.each { |ids, _| expect(ids).to contain_exactly(1, 1, 1, 2) }
  end

  it 'passes records directly without a transformation and caches missing and false results' do
    calls = []
    batch = described_class.new do |records|
      calls << records
      { records.first => false }
    end
    post.define_prelude(:visible, batch: batch)
    comment.define_prelude(:visible, batch: batch)
    records = [post.new(1), comment.new(2)]

    expect(records.map.with_prelude(&:visible)).to eq([false, nil])
    expect(records.map(&:visible)).to eq([false, nil])
    expect(calls).to eq([records])
  end

  it 'does not combine distinct callable objects that compare equal' do
    callable = Struct.new(:value) do
      def call(records)
        records.index_with(object_id)
      end
    end
    first = callable.new
    second = callable.new
    post.define_prelude(:author, batch: first)
    comment.define_prelude(:author, batch: second)

    records = [post.new(1), comment.new(2)]
    Prelude.preload(records, :author)
    expect(records.map(&:author)).to eq([first.object_id, second.object_id])
  end

  it 'keeps equal but distinct records when the batch operates on owners directly' do
    batch = described_class.new do |records|
      records.each_with_object({}.compare_by_identity) { |record, values| values[record] = record.object_id }
    end
    post.define_prelude(:identifier, batch: batch)
    records = [post.new(1), post.new(1)]
    Prelude.preload(records, :identifier)
    expect(records.map(&:identifier)).to eq(records.map(&:object_id))
  end
end
