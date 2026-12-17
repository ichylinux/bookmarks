class Users::RegistrationsController < Devise::RegistrationsController
  def destroy
    redirect_to new_account_deletion_path
  end
end
