class PostHookService
  include ::ResponseObjectConcern

  def reject(storage_request)
    @storage_request = storage_request

    path = "/fasp/rms/v0/hooks/reject"
    body = {
      hook: "reject",
      data: response_object_deleted_or_rejected(@storage_request.rejection_reason, @storage_request.rejection_reason_message),
    }
    server_request = FaspBase::Request.new(@storage_request.fasp_base_server)
    server_request.post(path, body: body)
    # do we want to do things when the request could not be delivered?
    # have a job that can be requeued?
  end

  def create(storage_request)
    @storage_request = storage_request

    path = "/fasp/rms/v0/hooks/reject"
    body = {
      hook: "create",
      data: response_object_success
    }
    server_request = FaspBase::Request.new(@storage_request.fasp_base_server)
    server_request.post(path, body: body)
  end

  def media_file = @storage_request.media_file
end
