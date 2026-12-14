class StorageRequest < ApplicationRecord
  REJECTION_RESPONSE_MAP = {
    private: "The ActivityPub object is not public",
    unrelated: "The media URL doesn't belong to the ActivityPub object",
    unreachable: "The ActivityPub object can't be reached",
    unsupported: "Content type not supported",
    other: "Other reason"
  }.freeze
  DELETION_REASONS = %w[deleted defederated moderated other]

  belongs_to :fasp_base_server, class_name: "FaspBase::Server"
  belongs_to :ap_object
  belongs_to :media_file, optional: true

  enum :state, [ :enqueued, :processing, :ok, :rejected ]

  validates :file_url, presence: true
  validates :rejection_reason, presence: { if: :rejected? }

  def reject!(reason)
    self.rejection_reason = reason
    rejected!
    PostHookService.new.reject(self)
  end

  def rejection_reason_message
    return unless rejection_reason

    REJECTION_RESPONSE_MAP[rejection_reason.to_sym]
  end
end
