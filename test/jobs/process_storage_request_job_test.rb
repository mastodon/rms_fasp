require "test_helper"

class ProcessStorageRequestJobTest < ActiveJob::TestCase
  include FaspBase::IntegrationTestHelper

  setup do
    @storage_request = storage_requests(:enqueued)
    @job = ProcessStorageRequestJob.new
    @server = fasp_base_servers(:mastodon_server)
    response = reject_response(@storage_request)
    @stub = stub_request_to(@server, :post, "/fasp/rms/v0/hooks/reject", 200, response)
  end

  test "when fetching an object fails with a client error the request is rejected" do
    [ 401, 403, 404, 410 ].each do |code|
      stub_failed_request(code)

      assert_no_enqueued_jobs do
        @job.perform(@storage_request)
      end

      assert @storage_request.reload.rejected?
    end
    assert_requested @stub, times: 4
  end

  test "when fetching an object fails with a server error an exception is raised" do
    [ 500, 502, 503, 504 ].each do |code|
      stub_failed_request(code)

      assert_raises HTTPX::Error do
        @job.perform(@storage_request)
      end
    end
  end

  test "when `cache-control` headers forbid caching the request is rejected" do
    %w[no-store private].each do |cache_directive|
      @storage_request.update!(state: :enqueued)

      headers = {
        "content-type": "image/png",
        "cache-control": cache_directive
      }
      stub_request(:get, @storage_request.file_url)
        .to_return(body: File.new(file_fixture("masti.png")), headers:)

      @job.perform(@storage_request)

      assert @storage_request.reload.rejected?
    end
    assert_requested @stub, times: 2
  end

  test "when the file type is not supported the request is rejected" do
    headers = { "content-type": "text/plain" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: "hello", headers:)

    @job.perform(@storage_request)

    assert @storage_request.reload.rejected?
    assert_requested @stub
  end

  test "when a matching `MediaFile` exists the request is attached to that and marked as `ok`" do
    media_file = media_files(:masti)
    response = success_response(@storage_request, media_file)
    stub = stub_request_to(@server, :post, "/fasp/rms/v0/hooks/reject", 200, response)

    headers = { "content-type": "image/png" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: File.new(file_fixture("masti.png")), headers:)

    assert_nil @storage_request.media_file

    @job.perform(@storage_request)

    assert_equal media_file, @storage_request.media_file
    assert @storage_request.ok?
    assert_requested stub
  end

  test "when no matching `MediaFile` exists the file is uploaded to S3, a new `MediaFile` is attached to the request and the request is marked `ok`" do
    response = success_response(@storage_request, nil)
    stub = stub_request_to(@server, :post, "/fasp/rms/v0/hooks/reject", 200, response)
    headers = { "content-type": "image/png" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: File.new(file_fixture("bluey.png")), headers:)

    s3_object_stub = Aws::S3::Object.new(ENV["S3_BUCKET"], "123", stub_responses: true)

    MediaFile.stub :s3_object, s3_object_stub do
      assert_difference -> { MediaFile.count } do
        @job.perform(@storage_request)
      end
    end

    media_file = @storage_request.media_file
    assert_equal "1da479151e0af9c9d66edb228fd318d95fc69c98e212efff8de448861020e6b85573fb526ad99dbffafa64f6bf3bbc7126a43e2ae290f90d3cb0cf4c45599d57", media_file.sha512
    assert @storage_request.ok?
    assert_equal 1, s3_object_stub.client.api_requests.size
    assert_equal :put_object, s3_object_stub.client.api_requests.first[:operation_name]
    assert_requested stub
  end

  test "it supports `content-type` headers with parameters" do
    response = success_response(@storage_request, nil)
    stub = stub_request_to(@server, :post, "/fasp/rms/v0/hooks/reject", 200, response)
    headers = { "content-type": "image/png; charset=utf-8" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: File.new(file_fixture("bluey.png")), headers:)

    s3_object_stub = Aws::S3::Object.new(ENV["S3_BUCKET"], "123", stub_responses: true)

    MediaFile.stub :s3_object, s3_object_stub do
      assert_difference -> { MediaFile.count } do
        @job.perform(@storage_request)
      end
    end

    media_file = @storage_request.media_file
    assert_equal "image/png", media_file.content_type
  end

  private

  def stub_failed_request(code)
    stub_request(:get, @storage_request.file_url)
      .to_return(status: code)
  end

  def reject_response(storage_request)
    {
      "hook": "reject",
      "data": {
        "id": storage_request.id,
        "activitypubId": storage_request.ap_object.uri,
        "originalUrl": storage_request.file_url,
        "status": "rejected",
        "reason": {
          "code": storage_request.rejection_reason,
          "message": storage_request.rejection_reason_message
        }
      }
    }
  end

  def success_response(storage_request, media_file)
    {
      "hook": "create",
      "data": {
        id: storage_request.id,
        activityPubId: storage_request.ap_object.uri,
        originalURL: storage_request.file_url,
        status: "ok",
        contentType: media_file&.content_type,
        contentLength: media_file&.file_size,
        contentDigest: media_file&.sha512,
        metadata: {
          height: media_file&.height,
          width: media_file&.width
        },
        extension: ".jpeg",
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
      }
    }.as_json
  end
end
