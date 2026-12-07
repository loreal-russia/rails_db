module RailsDb
  class SqlController < RailsDb::ApplicationController
    QUERY_LOG_ACTIONS = { 'index' => 'execute', 'execute' => 'execute', 'csv' => 'sql_csv', 'xls' => 'sql_xls' }.freeze

    self.write_actions = %w[import import_start]

    before_action :load_query, only: [:index, :execute, :csv, :xls]

    def index
    end

    def execute
      render :index
    end

    def csv
      file = Tempfile.new('results', Rails.root.join('tmp').to_s)
      @sql_query.write_csv(file)
      file.close
      send_file(file.path, type: 'text/csv; charset=utf-8; header=present', filename: 'results.csv')
    rescue StandardError => _e
      file&.close!
    end

    def xls
      render xlsx: 'xls', filename: 'results.xlsx'
    end

    def import
    end

    def import_start
      result    = Result.ok
      if result.ok?
        flash[:notice] = 'File was successfully imported'
      else
        flash[:alert] = "Error occurred during import: #{result.error.message}"
      end
      render :import
    end

    private

    def load_query
      @sql       = "#{params[:sql]}".strip
      @sql_query = RailsDb::SqlQuery.new(@sql).execute
      return unless @sql_query.valid?

      sql_history.add(@sql)
      data = @sql_query.data
      log_query(QUERY_LOG_ACTIONS.fetch(action_name),
                sql:        @sql,
                duration:   data.time,
                rows_count: (data.count unless data.is_error?),
                error:      data.error&.message)
    end

  end
end
