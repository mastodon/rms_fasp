require "test_helper"

class Fasp::Rms::V0::MediaTest < ActionDispatch::IntegrationTest
  setup do
    @server = fasp_base_servers(:mastodon_server)
  end

  test "unauthenticated access is prohibited" do
    storage_success = storage_requests(:successful_stored)
    get fasp_rms_v0_medium_path(storage_success.id), as: :json

    assert_response :unauthorized
  end

  test "authenticated request with accessible medium" do
    storage_success = storage_requests(:successful_stored)
    authenticated_headers = request_authentication_headers(@server, :get, fasp_rms_v0_medium_url(storage_success.id), "")

    get fasp_rms_v0_medium_path(storage_success.id), as: :json, headers: authenticated_headers
    assert_response :ok

    parsed_response = JSON.parse(response.body)

    assert parsed_response.is_a?(Hash)
    assert_equal success_response, parsed_response
  end

  test "authenticated request with rejected medium" do
    storage_reject = storage_requests(:one)
    authenticated_headers = request_authentication_headers(@server, :get, fasp_rms_v0_medium_url(storage_reject.id), "")


    get fasp_rms_v0_medium_path(storage_reject.id), as: :json, headers: authenticated_headers
    assert_response :ok

    parsed_response = JSON.parse(response.body)
    assert_equal reject_response, parsed_response
  end

  test "authenticated request with processing medium" do
    storage_processing = storage_requests(:processing)
    authenticated_headers = request_authentication_headers(@server, :get, fasp_rms_v0_medium_url(storage_processing.id), "")

    get fasp_rms_v0_medium_path(storage_processing.id), as: :json, headers: authenticated_headers
    assert_response :ok

    parsed_response = JSON.parse(response.body)
    assert_equal pending_response(:processing), parsed_response
  end

  test "authenticated request with enqueued medium" do
    storage_enqueued = storage_requests(:enqueued)
    authenticated_headers = request_authentication_headers(@server, :get, fasp_rms_v0_medium_url(storage_enqueued.id), "")

    get fasp_rms_v0_medium_path(storage_enqueued.id), as: :json, headers: authenticated_headers
    assert_response :ok

    parsed_response = JSON.parse(response.body)
    assert_equal pending_response(:enqueued), parsed_response
  end

  test "authenticated request with invalid id returns a 404 status" do
    authenticated_headers = request_authentication_headers(@server, :get, fasp_rms_v0_medium_url("abc123"), "")

    get fasp_rms_v0_medium_path("abc123"), as: :json, headers: authenticated_headers

    assert_response :not_found
  end

  test "successful deletion of a storage request and leave media file for other storage requests untouched" do
    server = fasp_base_servers(:mastodon_server)
    storage_success = storage_requests(:successful_stored)
    authenticated_headers = request_authentication_headers(server, :delete, fasp_rms_v0_medium_url(storage_success.id), "")
    authenticated_headers["RMS-Delete-Reason"] = "defederated"

    s3 = Aws::S3::Object.new(ENV["S3_BUCKET"], storage_success.id.to_s, stub_responses: true)
    Aws::S3::Object.stub :new, s3 do
      delete fasp_rms_v0_medium_path(storage_success.id), as: :json, headers: authenticated_headers
    end

    assert_response :no_content
    assert_empty s3.client.api_requests
    assert_nil StorageRequest.find_by(id: storage_success.id)
    assert MediaFile.find_by(id: storage_success.media_file_id).present? == true
    # removed url from ap_object
    assert ApObject.find_by(id: storage_success.ap_object_id).media_urls, [ "https://fedi.example.com/images/1.png" ]
  end

  test "successful deletion of a storage request, s3 file and related entries, when deletion reason is 'deleted' (original file has been deleted) without deduplication" do
    server = fasp_base_servers(:mastodon_server)
    storage_success = storage_requests(:accepted_image_2)
    authenticated_headers = request_authentication_headers(server, :delete, fasp_rms_v0_medium_url(storage_success.id), "")
    authenticated_headers["RMS-Delete-Reason"] = "deleted"

    s3 = Aws::S3::Object.new(ENV["S3_BUCKET"], storage_success.id.to_s, stub_responses: true)
    Aws::S3::Object.stub :new, s3 do
      delete fasp_rms_v0_medium_path(storage_success.id), as: :json, headers: authenticated_headers
    end

    assert_response :no_content
    assert_equal :delete_object, s3.client.api_requests.first[:operation_name]
    assert_nil StorageRequest.find_by(id: storage_success.id)
    assert_nil MediaFile.find_by(id: storage_success.media_file_id)
    assert ApObject.find_by(id: storage_success.ap_object_id).media_urls, [ "https://fedi.example.com/images/1.png" ]
  end

  test "successful deletion of a storage request and ap_object, leave s3 and media file untouched, when deletion reason is 'deleted' with deduplication" do
    server = fasp_base_servers(:mastodon_server)
    storage_success = storage_requests(:image_6)
    authenticated_headers = request_authentication_headers(server, :delete, fasp_rms_v0_medium_url(storage_success.id), "")
    authenticated_headers["RMS-Delete-Reason"] = "deleted"

    s3 = Aws::S3::Object.new(ENV["S3_BUCKET"], storage_success.id.to_s, stub_responses: true)
    Aws::S3::Object.stub :new, s3 do
      delete fasp_rms_v0_medium_path(storage_success.id), as: :json, headers: authenticated_headers
    end

    assert_response :no_content
    assert_empty s3.client.api_requests
    assert_nil StorageRequest.find_by(id: storage_success.id)
    assert MediaFile.find_by(id: storage_success.media_file_id)
    assert_nil ApObject.find_by(id: storage_success.ap_object_id)
  end

  test "successful deletion of a storage request, s3 file, ap object and media file when it's the only related object left" do
    server = fasp_base_servers(:mastodon_server)
    storage_success = storage_requests(:once_referenced_accepted)
    authenticated_headers = request_authentication_headers(server, :delete, fasp_rms_v0_medium_url(storage_success.id), "")
    authenticated_headers["RMS-Delete-Reason"] = "defederated"

    s3 = Aws::S3::Object.new(ENV["S3_BUCKET"], storage_success.id.to_s, stub_responses: true)
    Aws::S3::Object.stub :new, s3 do
      delete fasp_rms_v0_medium_path(storage_success.id), as: :json, headers: authenticated_headers
    end

    assert_response :no_content
    assert_equal :delete_object, s3.client.api_requests.first[:operation_name]
    assert_nil StorageRequest.find_by(id: storage_success.id)
    assert_nil MediaFile.find_by(id: storage_success.media_file_id)
    assert_nil ApObject.find_by(id: storage_success.ap_object_id)
  end

  private

  def reject_response
    {
     id: storage_requests(:one).id,
     activityPub: {
       id: storage_requests(:one).ap_object.uri
     },
     originalURL: storage_requests(:one).file_url,
     status: "rejected",
     reason: {
       code: storage_requests(:one).rejection_reason,
       message: "The ActivityPub object is not public"
     }
    }.as_json
  end

  def success_response
    {
     id: storage_requests(:successful_stored).id,
     activityPub: {
       id: storage_requests(:successful_stored).ap_object.uri
     },
     originalURL: storage_requests(:successful_stored).file_url,
     status: "ok",
     contentType: media_files(:photo).content_type,
     contentLength: media_files(:photo).file_size,
     contentDigest: media_files(:photo).sha512,
     metadata: {
       height: media_files(:photo).height,
       width: media_files(:photo).width
     },
     extension: ".jpeg",
     representations: []
    }.as_json
  end

  def pending_response(state)
    {
     id: storage_requests(state).id,
     activityPub: {
       id: storage_requests(state).ap_object.uri
     },
     originalURL: storage_requests(state).file_url,
     status: state.to_s
    }.as_json
  end
end
