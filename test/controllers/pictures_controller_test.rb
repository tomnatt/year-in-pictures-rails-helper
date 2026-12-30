require 'test_helper'

class PicturesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = users(:user_one)
    login_as @user
    @picture = pictures(:dan_january)
  end

  test 'must require authentication' do
    sign_out @user
    get pictures_url
    assert_response :redirect
  end

  test 'should get index' do
    get pictures_url
    assert_response :success
  end

  test 'should get new' do
    get new_picture_url
    assert_response :success
  end

  test 'should create picture' do
    assert_difference('Picture.count') do
      post pictures_url, params: { picture: {
        caption:     @picture.caption,
        description: @picture.description,
        image:       @picture.image,
        image_title: @picture.image_title,
        alt:         @picture.alt,
        month:       12,
        user_id:     @picture.user.id,
        year:        @picture.year
      } }
    end

    assert_redirected_to picture_url(Picture.last)
  end

  test 'should reject a duplicate submission' do
    attributes = @picture.attributes.except('id', 'created_at', 'updated_at')

    assert_no_difference('Picture.count') do
      post pictures_url, params: { picture: attributes }
    end

    assert_response :success
    assert_dom '#error_explanation li', text: 'Month already has a picture for this photographer and year'
  end

  test 'should report a month conflict when updating via JSON' do
    picture = pictures(:user_one_picture_to_delete)

    patch picture_url(picture, format: :json), params: { picture: { user_id: @user.id, month: @picture.month } }

    assert_response :unprocessable_content
    assert_equal ['already has a picture for this photographer and year'], response.parsed_body['month']
    assert_equal 2, picture.reload.month
  end

  test 'should show picture' do
    get picture_url(@picture)
    assert_response :success
  end

  test 'should get edit' do
    get edit_picture_url(@picture)
    assert_response :success
  end

  test 'should update picture' do
    patch picture_url(@picture), params: { picture: {
      caption:     @picture.caption,
      description: @picture.description,
      image:       @picture.image,
      image_title: @picture.image_title,
      user_id:     @picture.user.id,
      month:       @picture.month,
      year:        @picture.year
    } }
    assert_redirected_to picture_url(@picture)
  end

  test 'should destroy picture if owner' do
    assert_difference('Picture.count', -1) do
      delete picture_url(pictures(:user_one_picture_to_delete))
    end

    assert_redirected_to pictures_url
  end

  test 'should not destroy picture if not owner' do
    assert_no_difference('Picture.count') do
      delete picture_url(pictures(:user_two_picture_cant_delete))
    end

    assert_redirected_to root_url
  end

  test 'admin should be able to delete any picture' do
    sign_out @user
    login_as users(:admin_user)
    assert_difference('Picture.count', -1) do
      delete picture_url(pictures(:user_one_picture_to_delete))
    end

    assert_redirected_to pictures_url
  end
end
