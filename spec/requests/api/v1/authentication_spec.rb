# frozen_string_literal: true

require 'swagger_helper'

RSpec.describe 'API V1 Authentication', type: :request do
  let(:tenant) { create(:tenant) }
  let(:user) { create(:sales_maintain, username: 'testuser', password: 'password123', password_confirmation: 'password123', tenant: tenant) }

  # Helper to get tokens from login response
  def login_and_get_tokens(username, password)
    post '/api/v1/login', params: { username: username, password: password },
         headers: { 'Content-Type' => 'application/json' }, as: :json
    {
      access_token: response.headers['Authorization'],
      refresh_token: JSON.parse(response.body)['refresh_token']
    }
  end

  path '/api/v1/login' do
    post 'User login' do
      tags 'Authentication'
      consumes 'application/json'
      produces 'application/json'

      parameter name: :credentials, in: :body, schema: {
        type: :object,
        properties: {
          username: { type: :string, example: 'testuser' },
          password: { type: :string, example: 'password123' }
        },
        required: [ 'username', 'password' ]
      }

      response '200', 'Login successful' do
        let(:credentials) { { username: 'testuser', password: 'password123' } }
        before { user }

        schema type: :object,
          properties: {
            message: { type: :string, example: 'Login successful.' },
            token: { type: :string, description: 'JWT access token (1 day)' },
            refresh_token: { type: :string, description: 'Refresh token (30 days)' },
            user: {
              type: :object,
              properties: {
                id: { type: :integer },
                email: { type: :string },
                name: { type: :string },
                type: { type: :string, example: 'SalesMaintain' }
              }
            }
          },
          required: [ 'message', 'token', 'refresh_token', 'user' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['message']).to eq('Login successful.')
          expect(data['token']).to be_present
          expect(data['refresh_token']).to be_present
          expect(data['user']['id']).to eq(user.id)
          expect(data['user']['email']).to eq(user.email)
          expect(data['user']['name']).to eq(user.name)
          expect(data['user']['type']).to eq('SalesMaintain')
          expect(response.headers['Authorization']).to be_present
        end
      end

      response '401', 'Invalid credentials' do
        let(:credentials) { { username: 'testuser', password: 'wrongpassword' } }
        before { user }

        schema type: :object,
          properties: {
            error: { type: :string, example: 'Invalid username or password.' }
          },
          required: [ 'error' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['error']).to eq('Invalid username or password.')
        end
      end

      response '401', 'Non-existent user' do
        let(:credentials) { { username: 'nonexistent', password: 'password123' } }

        schema type: :object,
          properties: {
            error: { type: :string, example: 'Invalid username or password.' }
          },
          required: [ 'error' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['error']).to eq('Invalid username or password.')
        end
      end

      response '401', 'Unauthorized user type' do
        let(:regular_user) { create(:tenant_user, username: 'regularuser', password: 'password123', password_confirmation: 'password123', tenant: tenant) }
        let(:credentials) { { username: 'regularuser', password: 'password123' } }
        before { regular_user }

        schema type: :object,
          properties: {
            error: { type: :string, example: 'Your user role is not permitted to log in here.' }
          },
          required: [ 'error' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['error']).to eq('Your user role is not permitted to log in here.')
        end
      end
    end
  end

  path '/api/v1/logout' do
    delete 'User logout' do
      tags 'Authentication'
      consumes 'application/json'
      produces 'application/json'
      security [ Bearer: [] ]

      parameter name: :Authorization, in: :header, type: :string, required: true, description: 'Bearer token'

      response '200', 'Logout successful' do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' },
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        before { user } # Ensure user exists first

        schema type: :object,
          properties: {
            message: { type: :string, example: 'Successfully logged out.' }
          },
          required: [ 'message' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['message']).to eq('Successfully logged out.')
        end
      end

      response '401', 'Unauthorized - missing token' do
        let(:Authorization) { nil }

        schema type: :object,
          properties: {
            status: { type: :string, example: 'error' },
            message: { type: :string }
          }

        run_test!
      end
    end
  end

  path '/api/v1/check_token' do
    get 'Verify token validity' do
      tags 'Authentication'
      consumes 'application/json'
      produces 'application/json'
      security [ Bearer: [] ]

      parameter name: :Authorization, in: :header, type: :string, required: true, description: 'Bearer token'

      response '200', 'Token is valid' do
        let(:Authorization) do
          post '/api/v1/login', params: { username: 'testuser', password: 'password123' },
               headers: { 'Content-Type' => 'application/json' }, as: :json
          response.headers['Authorization']
        end

        before { user } # Ensure user exists first

        schema type: :object,
          properties: {
            message: { type: :string, example: 'Token is valid.' },
            user: {
              type: :object,
              properties: {
                id: { type: :integer },
                email: { type: :string },
                name: { type: :string },
                type: { type: :string, example: 'SalesMaintain' }
              }
            }
          },
          required: [ 'message', 'user' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['message']).to eq('Token is valid.')
          expect(data['user']['id']).to eq(user.id)
          expect(data['user']['email']).to eq(user.email)
          expect(data['user']['name']).to eq(user.name)
          expect(data['user']['type']).to eq('SalesMaintain')
        end
      end

      response '401', 'Invalid token' do
        let(:Authorization) { 'Bearer invalid_token' }

        schema type: :object,
          properties: {
            status: { type: :string, example: 'error' },
            message: { type: :string }
          }

        run_test!
      end

      response '401', 'Missing token' do
        let(:Authorization) { nil }

        schema type: :object,
          properties: {
            status: { type: :string, example: 'error' },
            message: { type: :string }
          }

        run_test!
      end
    end
  end

  path '/api/v1/refresh' do
    post 'Refresh authentication token' do
      tags 'Authentication'
      consumes 'application/json'
      produces 'application/json'

      parameter name: :refresh_params, in: :body, schema: {
        type: :object,
        properties: {
          refresh_token: { type: :string, description: 'Long-lived refresh token from login' }
        },
        required: [ 'refresh_token' ]
      }

      response '200', 'Token refreshed successfully' do
        let(:refresh_params) do
          user # Ensure user exists
          tokens = login_and_get_tokens('testuser', 'password123')
          { refresh_token: tokens[:refresh_token] }
        end

        schema type: :object,
          properties: {
            message: { type: :string, example: 'Token refreshed successfully.' },
            token: { type: :string, description: 'New JWT access token (1 day)' },
            user: {
              type: :object,
              properties: {
                id: { type: :integer },
                email: { type: :string },
                name: { type: :string },
                type: { type: :string, example: 'SalesMaintain' }
              }
            }
          },
          required: [ 'message', 'token', 'user' ]

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['message']).to eq('Token refreshed successfully.')
          expect(data['token']).to be_present
          expect(data['user']['id']).to eq(user.id)
          expect(data['user']['email']).to eq(user.email)
          expect(data['user']['name']).to eq(user.name)
          expect(data['user']['type']).to eq('SalesMaintain')
          expect(response.headers['Authorization']).to be_present
        end
      end

      response '400', 'Missing refresh token' do
        let(:refresh_params) { {} }

        schema type: :object,
          properties: {
            error: { type: :string, example: 'Refresh token is required.' }
          }

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['error']).to eq('Refresh token is required.')
        end
      end

      response '401', 'Invalid refresh token' do
        let(:refresh_params) { { refresh_token: 'invalid_refresh_token_xyz' } }

        schema type: :object,
          properties: {
            error: { type: :string, example: 'Invalid or expired refresh token. Please login again.' }
          }

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data['error']).to eq('Invalid or expired refresh token. Please login again.')
        end
      end
    end
  end
end
