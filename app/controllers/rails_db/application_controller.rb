module RailsDb
  class ApplicationController < ActionController::Base
    helper :all
    helper_method :per_page, :sql_history

    class_attribute :write_actions, default: []

    before_action :verify_access
    before_action :forbid_write_actions

    protect_from_forgery with: :exception

    if RailsDb.http_basic_authentication_enabled
      http_basic_authenticate_with name: RailsDb.http_basic_authentication_user_name,
                                   password: RailsDb.http_basic_authentication_password
    end

    private

    def verify_access
      result = RailsDb.verify_access_proc.call(self)
      redirect_to('/', error: 'Access Denied', status: 401) unless result
    end

    def forbid_write_actions
      head :forbidden if RailsDb.read_only && write_actions.include?(action_name)
    end

    def per_page
      params[:per_page] || session[:per_page]
    end

    def rails_db_current_user_id
      return @rails_db_current_user_id if defined?(@rails_db_current_user_id)
      @rails_db_current_user_id = RailsDb.current_user_id_proc.call(self)
    end

    def sql_history
      @sql_history ||= RailsDb::History.new(session, rails_db_current_user_id)
    end

    def log_query(action, sql:, duration: nil, rows_count: nil, error: nil)
      return unless RailsDb.on_query
      RailsDb.on_query.call(
        user_id:     rails_db_current_user_id,
        action:      action,
        sql:         sql,
        duration_ms: duration && (duration * 1000).round,
        rows_count:  rows_count,
        error:       error
      )
    end

    # Yields to run the query; the block returns the number of rows.
    def track_query(action, sql)
      t0 = Time.now
      rows_count = yield
      log_query(action, sql: sql, duration: Time.now - t0, rows_count: rows_count)
    rescue StandardError => e
      log_query(action, sql: sql, duration: Time.now - t0, error: e.message)
      raise
    end

  end
end
