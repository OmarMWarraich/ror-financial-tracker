class User < ApplicationRecord
  has_many :research_chat_sessions, dependent: :delete_all
  has_one :sandbox_account, dependent: :restrict_with_error
  has_many :research_documents, dependent: :restrict_with_error
  has_many :research_embedding_spaces, dependent: :restrict_with_error
  has_many :research_retrievals, dependent: :restrict_with_error
  has_many :research_ingestions, dependent: :restrict_with_error
  has_many :research_embedding_attempts, dependent: :restrict_with_error
  has_many :research_agent_runs, dependent: :restrict_with_error
  has_many :research_model_attempts, dependent: :restrict_with_error
  has_many :research_conversations, dependent: :restrict_with_error
  has_many :research_messages, dependent: :restrict_with_error
  has_many :research_tool_attempts, dependent: :restrict_with_error
  has_many :broker_connections, dependent: :destroy
  has_one :equibles_connection, dependent: :destroy
  has_many :user_stocks
  has_many :stocks, through: :user_stocks
  has_many :friendships
  has_many :friends, through: :friendships
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  validates :password,
            format: { with: /[0-9]/, message: "must include at least one number" },
            if: -> { password.present? }
  validates :password,
            format: { with: /[^[:alnum:][:space:]]/, message: "must include at least one special character" },
            if: -> { password.present? }

  def stock_already_tracked?(ticker_symbol)
    stock = Stock.check_db(ticker_symbol)
    return false unless stock
    stocks.where(id: stock.id).exists?
  end

  def under_stock_limit?
    stocks.count < 10
  end

  def can_track_stock?(ticker_symbol)
    under_stock_limit? && !stock_already_tracked?(ticker_symbol)
  end

  def full_name
    return "#{first_name} #{last_name}".titleize if first_name.present? || last_name.present?
    "Anonymous"
  end

  def self.search(param)
    pattern = "%#{param.strip}%"
    priority = sanitize_sql_array(["CASE WHEN first_name LIKE :term THEN 0 WHEN last_name LIKE :term THEN 1 ELSE 2 END", term: pattern])
    where("first_name LIKE :term OR last_name LIKE :term OR email LIKE :term", term: pattern)
      .order(Arel.sql(priority), :id).limit(20)
  end

  def except_current_user(users)
    users.reject { |user| user.id == self.id }
  end

  def not_friends_with?(friend_id)
    !self.friends.where(id: friend_id).exists?
  end
end
