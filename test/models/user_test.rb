require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "password requires at least one number" do
    user = User.new(email: "number-required@example.test", password: "Password!", password_confirmation: "Password!")

    assert_not user.valid?
    assert_includes user.errors[:password], "must include at least one number"
  end

  test "password requires at least one special character" do
    user = User.new(email: "special-required@example.test", password: "Password123", password_confirmation: "Password123")

    assert_not user.valid?
    assert_includes user.errors[:password], "must include at least one special character"
  end

  test "password accepts a 14 character password with a number and special character" do
    user = User.new(email: "complex-password@example.test", password: "SecurePass123!", password_confirmation: "SecurePass123!")

    assert_predicate user, :valid?
  end

  test "password accepts no more than 25 characters" do
    password = "A" * 22 + "1a!"

    user = User.new(email: "maximum-password@example.test", password:, password_confirmation: password)

    assert_predicate user, :valid?
  end

  test "password rejects fewer than 14 characters" do
    user = User.new(email: "short-password@example.test", password: "SecurePass12!", password_confirmation: "SecurePass12!")

    assert_not user.valid?
    assert user.errors.added?(:password, :too_short, count: 14)
  end

  test "password rejects more than 25 characters" do
    password = "A" * 23 + "1a!"
    user = User.new(email: "long-password@example.test", password:, password_confirmation: password)

    assert_not user.valid?
    assert user.errors.added?(:password, :too_long, count: 25)
  end

  test "editing an existing user does not require a password change" do
    user = users(:one)
    user.first_name = "Updated"

    assert_predicate user, :valid?
  end

  test "tracking is scoped to the user's normalized ticker" do
    assert users(:one).stock_already_tracked?(" aapl ")
    assert_not users(:two).stock_already_tracked?("AAPL")
    assert_not users(:one).can_track_stock?("aapl")
    assert users(:two).can_track_stock?("AAPL")
    assert_not users(:one).stock_already_tracked?("UNKNOWN")
  end

  test "tracking allows nine stocks but not ten" do
    user = users(:one)
    8.times do |index|
      user.stocks.create!(ticker: "LIMIT#{index}", name: "Limit #{index}", last_price: 1)
    end
    assert user.under_stock_limit?
    assert user.can_track_stock?("MSFT")

    user.stocks << stocks(:two)
    assert_not user.under_stock_limit?
    assert_not user.can_track_stock?("UNTRACKED")
    assert users(:two).under_stock_limit?
  end

  test "search matches names and email and excludes the signed in user" do
    assert_includes User.search(" Alice "), users(:one)
    assert_includes User.search("Tracker"), users(:two)
    assert_includes User.search("carol@example.test"), users(:three)
    assert_empty users(:one).except_current_user(User.search("alice"))
  end

  test "friendships are directional and scoped to their owner" do
    assert_not users(:one).not_friends_with?(users(:two).id)
    assert users(:two).not_friends_with?(users(:one).id)
    assert users(:one).not_friends_with?(users(:three).id)
  end

  test "full name falls back for unnamed users" do
    assert_equal "Alice Investor", users(:one).full_name
    assert_equal "Anonymous", User.new.full_name
  end
end
