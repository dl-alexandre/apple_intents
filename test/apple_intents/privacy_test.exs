defmodule AppleIntents.PrivacyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias AppleIntents
  alias AppleIntents.Privacy

  defmodule PhotoIntent do
    use AppleIntents.Intent, intent: "OrganizePhotos"
    use AppleIntents.Delegated, task: "organize_photos", require_approval: true
  end

  @valid_categories ~w(user_id image_metadata photos)

  test "manifest/2 includes intent id and declared categories" do
    manifest = Privacy.manifest(PhotoIntent, categories: [:image_metadata, :user_id])

    assert manifest["intent"] == "OrganizePhotos"
    assert manifest["data_categories"] == ["image_metadata", "user_id"]
    assert is_list(manifest["NSPrivacyCollectedDataTypes"])
    assert manifest["NSPrivacyAccessedAPIs"] == []
  end

  test "validate/1 accepts well-formed manifests" do
    manifest = Privacy.manifest(PhotoIntent, categories: @valid_categories)

    assert :ok = Privacy.validate(manifest)
    assert :ok = AppleIntents.validate_privacy(manifest)
  end

  test "validate/1 rejects missing required keys" do
    assert {:error, "missing keys: " <> _} = Privacy.validate(%{"intent" => "OrganizePhotos"})
  end

  test "validate/1 rejects unknown data categories" do
    manifest =
      Privacy.manifest(PhotoIntent, categories: @valid_categories)
      |> Map.put("data_categories", ["user_id", "not_a_real_category"])

    assert {:error, "invalid categories: " <> _} = Privacy.validate(manifest)
  end

  test "to_json/2 returns decodable JSON with stable intent metadata" do
    json = Privacy.to_json(PhotoIntent, categories: [:photos])

    assert %{"intent" => "OrganizePhotos", "data_categories" => ["photos"]} = Jason.decode!(json)
    assert :ok = Privacy.validate(Jason.decode!(json))
  end

  property "manifest categories round-trip through validate/1" do
    check all(
            categories <-
              list_of(
                member_of(
                  ~w(user_id device_context image_metadata location contact_info health fitness photos)
                ),
                max_length: 4
              )
          ) do
      manifest = Privacy.manifest(PhotoIntent, categories: categories)

      assert manifest["data_categories"] == categories
      assert :ok = Privacy.validate(manifest)
    end
  end

  property "privacy_to_json/2 decodes to a valid manifest" do
    check all(
            categories <-
              list_of(
                member_of(
                  ~w(user_id device_context image_metadata location contact_info health fitness photos)
                ),
                max_length: 3
              )
          ) do
      json = AppleIntents.privacy_to_json(PhotoIntent, categories: categories)
      decoded = Jason.decode!(json)

      assert decoded["intent"] == "OrganizePhotos"
      assert :ok = AppleIntents.validate_privacy(decoded)
    end
  end
end
