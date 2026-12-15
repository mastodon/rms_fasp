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
    send_reject_hook
  end

  def rejection_reason_message
    return unless rejection_reason

    REJECTION_RESPONSE_MAP[rejection_reason.to_sym]
  end

  def send_create_hook
    path = "/fasp/rms/v0/hooks/reject"
    body = {
      hook: "create",
      data: response_object_success
    }
    server_request = FaspBase::Request.new(fasp_base_server)
    server_request.post(path, body: body)
  end

  def as_json
    case state
    when "enqueued", "processing"
      shared_response_base
    when "ok"
      response_object_success
    when "rejected"
      response_object_rejected
    end
  end

  private

  def response_object_success
    shared_response_base.merge({
      contentType: media_file.content_type,
      contentLength: media_file.file_size,
      contentDigest: media_file.sha512,
      metadata: {
        height: media_file.height,
        width: media_file.width
      },
      extension: Rack::Mime::MIME_TYPES.key(media_file.content_type),
      representations: [
        {
          "type": "image",
          "contentTypes": [
            "image/png",
            "image/jpeg",
            "image/webp"
          ]
        }
      ]
    })
  end

  def shared_response_base
    {
      id: id,
      activityPubId: ap_object.uri,
      originalURL: file_url,
      status: state
    }
  end

  def response_object_rejected
    shared_response_base.merge({
     reason: {
       code: rejection_reason,
       message: rejection_reason_message
     }
    })
  end

  def response_object_deleted_or_rejected(reason, message)
    shared_response_base.merge({
     reason: {
       code: reason,
       message: message
     }
    })
  end

  def send_reject_hook
    path = "/fasp/rms/v0/hooks/reject"
    body = {
      hook: "reject",
      data: response_object_rejected
    }
    server_request = FaspBase::Request.new(fasp_base_server)
    server_request.post(path, body: body)

    # TODO: enqueue when response is not successful
  end
end
