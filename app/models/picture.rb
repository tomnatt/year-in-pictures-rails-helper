require 'date_service'

# Picture model
class Picture < ApplicationRecord
  attr_reader :photographers

  belongs_to :user

  validates :image_title,
            :caption,
            :description,
            :month,
            :year,
            :alt,
            :image, presence: true

  validates :month, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 12 }
  validates :year, numericality: { only_integer: true }
  validates :month, uniqueness: { scope: [:user_id, :year] }

  after_initialize :default_values
  before_validation :populate_image_file
  before_save :strip_whitespace

  scope :sort_by_date_user, lambda {
    eager_load(:user)
      .order(year: :desc)
      .order(month: :desc)
      .order('users.fullname asc')
  }

  scope :sorted_filtered_for_admin, lambda { |year|
    sort_by_date_user.where(year: year)
  }

  scope :sorted_filtered_for_user, lambda { |user|
    sort_by_date_user.where(user_id: user.id)
  }

  scope :month_year_for_user_count, lambda { |month, year, user|
    where(user_id: user.id)
      .where(month:)
      .where(year:)
      .count
  }

  def default_values
    self.month ||= DateService.define_last_month
    self.year ||= DateService.year_for_last_month
  end

  def populate_image_file(extension = 'jpg')
    # "X and Y" to "x-y", "A B" to "a_b", "o'bar" to "obar"
    person_name = user.fullname
                      .gsub(' and ', '-')
                      .tr(' ', '_')
                      .delete("'")
                      .downcase
    self.image = "#{month.to_s.rjust(2, '0')}-#{person_name}.#{extension}"
  end

  def strip_whitespace
    image_title.strip!
    caption.strip!
    description.strip!
    alt.strip!
  end

  # Placeholder picture, for display when a picture is missing
  def self.placeholder(photographer)
    picture = Picture.new
    picture.user = User.find_by_fullname_or_placeholder(photographer)
    picture.image_title = 'Placeholder'
    picture.caption = 'Placeholder'
    picture.description = 'Placeholder'
    picture.alt = 'Placeholder'
    picture.populate_image_file('png')

    picture
  end

  # Going to brute force this output until I find something nicer
  # to do the YAML (with nice formatting) and the line breaks
  # WARNING: syntax highlighting doesn't like this
  def yaml_output
    <<YAML
  -
    image: #{image}
    image_title: "#{image_title}"
    caption: "#{caption}"
    description: #{description.inspect.gsub('\\r\\n\\r\\n', '<br ><br >')}
    alt: #{alt.inspect}
    month: #{Date::MONTHNAMES[month].downcase}
    photographer: #{user.id}
YAML
  end
end
