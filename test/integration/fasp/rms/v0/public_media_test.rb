require "test_helper"

class Fasp::Rms::V0::PublicMediaTest < ActionDispatch::IntegrationTest
  test "with invalid signature access is prohibited" do
    storage_request_id = storage_requests(:successful_stored).id
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/376926767/"
    sig = create_signature

    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png"), as: :json

    assert_response :not_found
  end

  test "valid request next larger sized option" do
    storage_request_id = storage_requests(:successful_stored_big_avatar).id
    any = "r/image"
    params = { wh: "1800" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/O3vefywFUqwgyv8rm3EZwVwJp8dQ9eQB1JScff392Kg/w:2000/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS83/Nzc5MzkxMjU.png"
  end

  test "valid request returns next larger sized option" do
    storage_request_id = storage_requests(:successful_stored_medium_avatar).id
    any = "r/image"
    params = { wh: "500" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/g3hGvpjGuRs3jNRwXIyFiJBSYnWu5SnmrHc6h6NlfzY/w:600/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS85/NDUyNDczODY.png"
  end

  test "valid request, fitted size requested" do
    storage_request_id = storage_requests(:successful_stored_big_avatar).id
    any = "r/image"
    params = { wh: "1200" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/IvXP8N9QmU9tj5hQ9PHKs_CdT5GI5Dh-IUIadVyd6b4/w:1200/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS83/Nzc5MzkxMjU.png"
  end

  test "valid request with size requested smaller than the actual image, returns next larger option, image in original size" do
    storage_request_id = storage_requests(:successful_stored).id
    any = "r/image"
    params = { wh: "1000" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/GHlfH8yyJsTvTVwa2xx5LLCo0jr4foZt0HcXiwj9ajU/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NDc1NzEyMjQ.png"
  end

  test "valid request without requsted size, returns original image" do
    storage_request_id = storage_requests(:successful_stored).id
    any = "r/image"
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/GHlfH8yyJsTvTVwa2xx5LLCo0jr4foZt0HcXiwj9ajU/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NDc1NzEyMjQ.png"
  end

  test "valid request, fitted size requested, which is larger than the actual image, returns image in original size" do
    storage_request_id = storage_requests(:successful_stored_medium_avatar).id
    any = "r/image"
    params = { wh: "1200" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/7kYLzORSTRInGoZ1vABH5RfliDS1lvPULvjB4Fnphzc/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS85/NDUyNDczODY.png"
  end

  test "valid request, with original size smaller than predefined size options, returns image in original size" do
    storage_request_id = storage_requests(:accepted).id
    any = "r/image"
    params = { wh: "500" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/Qb-vPRGOowynBtJpn9JK_quPUgar2xncdUL0AkRMbHg/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid request, larger requested than predefined size options, returns next larger option, image in original size(3200px)" do
    storage_request_id = storage_requests(:successful_stored_big_avatar).id
    any = "r/image"
    params = { wh: "2200" }
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any, params: params), headers: { "Accept" =>  "image/jpg" }, as: :json

    assert_redirected_to "http://localhost:8080/vcr7-Xm9Y_V5S_L4VM-M_Fts7M3zbWXucfchi2gkMwI/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS83/Nzc5MzkxMjU.png"
  end

  test "valid request without :any path segment" do
    storage_request_id = storage_requests(:accepted).id
    any = nil
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png"), headers: { "Accept" =>  "image/png" }, as: :json

    assert_redirected_to "http://localhost:8080/Qb-vPRGOowynBtJpn9JK_quPUgar2xncdUL0AkRMbHg/czM6Ly9maWxlcy5l/eGFtcGxlLmNvbS8z/NzY5MjY3Njc.png"
  end

  test "valid signature request with invalid id returns a 404 status" do
    storage_request_id = 12345567
    any = "thumbnail"
    @url = "http://www.example.com/fasp/rms/v0/p/mastodon-example-com/#{storage_request_id}"
    sig = create_signature
    get fasp_rms_v0_path(id: storage_request_id, namespace: "mastodon-example-com", sig: sig, ext: "png", any: any), as: :json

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
