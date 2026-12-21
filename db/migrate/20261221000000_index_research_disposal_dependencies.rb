class IndexResearchDisposalDependencies < ActiveRecord::Migration[7.1]
  disable_ddl_transaction!

  def change
    add_index :research_retrievals, :selection, using: :gin, opclass: :jsonb_path_ops, algorithm: :concurrently
    add_index :research_messages, :sources, using: :gin, opclass: :jsonb_path_ops, algorithm: :concurrently
  end
end