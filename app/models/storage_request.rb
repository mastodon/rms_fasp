class StorageRequest < ApplicationRecord
  REJECTION_RESPONSE_MAP = {
    RE001: "The ActivityPub object is not public",
    RE002: "The media URL doesn't belong to the ActivityPub object",
    RE003: "The ActivityPub object can't be reached",
    RE004: "Content type not supported",
    RE900: "Other reason"
  }.freeze

  belongs_to :fasp_base_server, class_name: "FaspBase::Server"
  belongs_to :ap_object
  belongs_to :media_file, optional: true

  enum :state, [ :enqueued, :processing, :ok, :rejected ]

  validates :file_url, presence: true
  validates :rejection_reason, presence: { if: :rejected? }

  def reject!(reason)
    self.rejection_reason = reason
    rejected!
  end

  def rejection_reason_message
    REJECTION_RESPONSE_MAP[rejection_reason.to_sym]
  end
end
