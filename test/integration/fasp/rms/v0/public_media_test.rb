require "test_helper"

class Fasp::Rms::V0::PublicMediaTest < ActionDispatch::IntegrationTest
  test "with invalid signature access is prohibited" do
    storage_request_id = storage_requests(:accepted).id
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/376926767.png"
    sig = create_signature
    invalid_sig = sig + "9g==\n"

    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", ext: "png"), params: { sig: invalid_sig }, as: :json

    assert_response :not_found
  end

  test "valid request with accessible medium" do
    storage_request_id = storage_requests(:accepted).id
    any = "thumbnail/500"
    params = { crop: "center", resize: "fit" }
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{storage_request_id}/#{any}.png?crop=center&resize=fit"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", ext: "png", any: any, sig: sig, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to  "http://localhost:8080/jpgbPfXNQ9KrkzcqrtTyKdUhDYJ11Ag56GlV7Cs2TCk/rt:fit/w:500/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request with all possible options" do
    storage_request_id = storage_requests(:accepted).id
    any = "thumbnail/500/100"
    params = { crop: "smart", resize: "fit" }
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{storage_request_id}/#{any}.png?crop=smart&resize=fit"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", ext: "png", any: any, sig: sig, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to  "http://localhost:8080/0sBZSOs_ySOyL5JYEhSFSDr_aldXgjvU2MKDreWZOAg/rs:fit:500:100/g:sm/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request without :any path segment" do
    storage_request_id = storage_requests(:accepted).id
    any = nil
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{storage_request_id}.png"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", ext: "png", sig: sig), headers: { "Accept" =>  "image/png" }, as: :json

    assert_redirected_to "http://localhost:8080/Qb-vPRGOowynBtJpn9JK_quPUgar2xncdUL0AkRMbHg/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid signature request with invalid id returns a 404 status" do
    storage_request_id = 12345567
    any = "/s/300/400"
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/#{any}/#{storage_request_id}.png"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", ext: "png", any: any, sig: sig), as: :json

    assert_response :not_found
  end

  private

  def create_signature
    server = fasp_base_servers(:mastodon_server)
    private_pem = server.fasp_private_key_pem
    key = OpenSSL::PKey.read(private_pem)

    server.update!(public_key_pem: key.public_to_pem)
    digest = Digest::SHA256.base64digest(@url)
    sign = key.sign(nil, digest)
    Base64.encode64(sign)
  end
end
