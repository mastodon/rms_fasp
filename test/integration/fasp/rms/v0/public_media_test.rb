require "test_helper"

class Fasp::Rms::V0::PublicMediaTest < ActionDispatch::IntegrationTest
  test "with invalid signature access is prohibited" do
    storage_request_id = storage_requests(:accepted).id
    @url = "http://www.example.com/fasp/rms/mastodon-example-com/376926767/"
    sig = create_signature

    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png"), as: :json

    assert_response :not_found
  end

  test "valid request with accessible medium" do
    storage_request_id = storage_requests(:accepted).id
    any = "r/thumbnail"
    params = { wh: "500" }
    @url = "http://www.example.com/rms/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to  "http://localhost:8080/6zNLXOOYGbY836bnLN662NG2n7R0JgSANGYpCZruiNU/w:500/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request with all possible options" do
    storage_request_id = storage_requests(:accepted).id
    any = "r/thumbnail"
    params = { wh: "500", hh: "100" }
    @url = "http://www.example.com/rms/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to  "http://localhost:8080/SuZlKCcNm3g2Xxx0Jl27YmFUjiDuVumB7Kbi1D3FCcA/s:500:100/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request without :any path segment" do
    storage_request_id = storage_requests(:accepted).id
    any = nil
    @url = "http://www.example.com/rms/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png"), headers: { "Accept" =>  "image/png" }, as: :json

    assert_redirected_to "http://localhost:8080/Qb-vPRGOowynBtJpn9JK_quPUgar2xncdUL0AkRMbHg/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid signature request with invalid id returns a 404 status" do
    storage_request_id = 12345567
    any = "thumbnail"
    @url = "http://www.example.com/rms/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any), as: :json

    assert_response :not_found
  end

  private

  def create_signature
    server = fasp_base_servers(:mastodon_server)
    private_pem = server.fasp_private_key_pem
    key = OpenSSL::PKey.read(private_pem)

    server.update!(public_key_pem: key.public_to_pem)
    digest = Digest::SHA256.digest(@url)
    sign = key.sign(nil, digest)
    Base64.urlsafe_encode64(sign)
  end
end
