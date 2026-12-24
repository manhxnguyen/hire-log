# Deletes everything of a closed account (Accounts::Destroy). Safe to run again: it continues with
# whatever is left. A job of the user that was still running may add a row meanwhile, which makes
# the last step fail; the next attempt deletes that too.
class AccountDestroyJob < ApplicationJob
  BATCH_SIZE = 1000
  # In this order nothing points at a deleted row. The history, interview rounds and contact links
  # of the applications cascade in the database.
  TABLES = [ LlmUsage, Application, Contact, Company, Identity, Session ].freeze

  retry_on StandardError, attempts: 3, wait: :polynomially_longer do |job, error|
    Rails.logger.error("Account deletion failed: user=#{job.arguments.first} #{error.class}")
    Rails.error.report(error, handled: true)
    raise error # stays in the list of failed jobs, to be run again
  end

  def perform(user_id)
    Export.where(user_id:).find_each(&:remove!)
    TABLES.each { it.where(user_id:).in_batches(of: BATCH_SIZE).delete_all }
    User.where(id: user_id).delete_all
    Rails.logger.info("Account deleted: user=#{user_id}")
  end
end
