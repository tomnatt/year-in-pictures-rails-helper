require 'date_service'

class PicturesController < ApplicationController
  before_action :set_picture, only: [:show, :edit, :update, :destroy]
  before_action :check_user_authorised, only: [:show, :edit, :update, :destroy]
  before_action :set_users, only: [:new, :edit, :create, :update]

  # GET /pictures
  # GET /pictures.json
  def index
    last_month = DateService.define_last_month
    @last_month_name = Date::MONTHNAMES[last_month]
    @last_month_pictures = Picture.where(month: last_month, year: DateService.year_for_last_month)
    @pictures = set_picture_list

    # Construct a hash of { photographer => picture_submitted } then sort
    pictures_by_user_id = @last_month_pictures.index_by(&:user_id)
    @photographers = {}
    User.all_active.each do |user|
      @photographers[user.fullname] = pictures_by_user_id[user.id]
    end
    @photographers = @photographers.sort_by { |photographer, _picture| photographer }
  end

  # GET /pictures/1
  # GET /pictures/1.json
  def show; end

  # GET /pictures/new
  def new
    @picture = Picture.new
    @picture.user = current_user

    return unless current_user.picture_for_last_month?

    @picture.month, @picture.year = DateService.increment_last_month
  end

  # GET /pictures/1/edit
  def edit; end

  # POST /pictures
  # POST /pictures.json
  # rubocop:disable-next Metrics/AbcSize
  def create
    redirect_to root_url and return unless check_ownership?(picture_params[:user_id])

    @picture = Picture.new(picture_params)
    respond_to do |format|
      if save_picture
        format.html { redirect_to @picture, notice: I18n.t('pictures.create_success') }
        format.json { render :show, status: :created, location: @picture }
      else
        format.html { render :new }
        format.json { render json: @picture.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /pictures/1
  # PATCH/PUT /pictures/1.json
  # rubocop:disable-next Metrics/AbcSize
  def update
    redirect_to root_url and return unless check_ownership?(picture_params[:user_id])

    @picture.assign_attributes(picture_params)
    respond_to do |format|
      if save_picture
        format.html { redirect_to @picture, notice: I18n.t('pictures.update_success') }
        format.json { render :show, status: :ok, location: @picture }
      else
        format.html { render :edit }
        format.json { render json: @picture.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /pictures/1
  # DELETE /pictures/1.json
  def destroy
    @picture.destroy
    respond_to do |format|
      format.html { redirect_to pictures_url, notice: I18n.t('pictures.destroy_success') }
      format.json { head :no_content }
    end
  end

  private

  def save_picture
    @picture.save
  rescue ActiveRecord::RecordNotUnique
    # Another request may have saved the same month after validation.
    @picture.validate
    raise unless @picture.errors.of_kind?(:month, :taken)

    false
  end

  # Use callbacks to share common setup or constraints between actions.
  def set_picture
    @picture = Picture.find(params.expect(:id))
  end

  def check_user_authorised
    return if @picture.user == current_user || current_user.admin?

    redirect_to root_url
  end

  def check_ownership?(id)
    return true if id.to_i == current_user.id.to_i || current_user.admin?

    false
  end

  def set_users
    @users = User.all_active.order(:fullname)
  end

  def set_picture_list
    year = params[:year] || Date.current.year
    current_user.admin? ? Picture.sorted_filtered_for_admin(year) : Picture.sorted_filtered_for_user(current_user)
  end

  # Never trust parameters from the scary internet, only allow the accepted list through.
  def picture_params
    params.expect(picture: [:user_id,
                            :image_title,
                            :caption,
                            :description,
                            :month,
                            :year,
                            :image,
                            :alt])
  end
end
