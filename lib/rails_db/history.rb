module RailsDb
  # Query history of one user, kept in the user's session.
  # The session is shared with the host app and is read on every request, so its size is limited.
  class History
    SESSION_KEY       = 'rails_db_history'.freeze
    MAX_QUERIES       = 50
    MAX_QUERY_LENGTH  = 10_000
    MAX_TOTAL_LENGTH  = 50_000

    def initialize(session, user_id)
      @session = session
      @user_id = user_id
    end

    def add(sql)
      return if sql.blank? || sql.length > MAX_QUERY_LENGTH

      list = stored_queries - [sql]
      list.push(sql)
      list.shift while list.size > MAX_QUERIES || list.sum(&:length) > MAX_TOTAL_LENGTH
      @session[SESSION_KEY] = { 'user_id' => @user_id, 'queries' => list }
    end

    # Newest first
    def queries
      stored_queries.reverse
    end

    private

    def stored_queries
      data = @session[SESSION_KEY]
      return [] unless data.is_a?(Hash) && data['user_id'] == @user_id

      Array(data['queries'])
    end

  end
end
