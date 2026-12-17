require "test_helper"

class MediaFileTest < ActiveSupport::TestCase
  test "#sha512_rfc9530 returns the digest in RFC9530 format" do
    media_file = MediaFile.new(sha512: "68656c6c6f20776f726c64")

    assert_equal "sha-512:aGVsbG8gd29ybGQ=:", media_file.sha512_rfc9530
  end
end
