require "test_helper"

class ProcessStorageRequestJobTest < ActiveJob::TestCase
  setup do
    @storage_request = storage_requests(:enqueued)
    @job = ProcessStorageRequestJob.new
  end

  test "when fetching an object fails with a client error the request is rejected" do
    [ 401, 403, 404, 410 ].each do |code|
      stub_failed_request(code)

      assert_no_enqueued_jobs do
        @job.perform(@storage_request)
      end

      assert @storage_request.reload.rejected?
    end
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
  end

  test "when the file type is not supported the request is rejected" do
    headers = { "content-type": "text/plain" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: "hello", headers:)

    @job.perform(@storage_request)

    assert @storage_request.reload.rejected?
  end

  test "when a matching `MediaFile` exists the request is attached to that and marked as `ok`" do
    media_file = media_files(:masti)

    headers = { "content-type": "image/png" }
    stub_request(:get, @storage_request.file_url)
      .to_return(body: File.new(file_fixture("masti.png")), headers:)

    assert_nil @storage_request.media_file

    @job.perform(@storage_request)

    assert_equal media_file, @storage_request.media_file
    assert @storage_request.ok?
  end

  test "when no matching `MediaFile` exists the file is uploaded to S3, a new `MediaFile` is attached to the request and the request is marked `ok`" do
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
  end

  private

  def stub_failed_request(code)
    stub_request(:get, @storage_request.file_url)
      .to_return(status: code)
  end
end
