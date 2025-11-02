module Api
  module V1
    class HelloController < ApplicationController
      # GET /api/v1/hello
      def index
        result = HelloService.new.greet
        render json: result, status: :ok
      end
    end
  end
end
