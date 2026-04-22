require 'telegram/bot'
require 'faraday'

# Подключаем файлы нашей системы
$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))
require 'job_market_analytics'
require_relative 'states'
require_relative 'ui_helpers'

TOKEN = '8765953866:AAENBh7dMB5yzEwJWcpCp9PWOooypxSAmOg'

puts "🚀 Бот запущен! Ожидание сообщений..."

Telegram::Bot::Client.run(TOKEN) do |bot|
  bot.listen do |update|
    begin
      case update
      # 1. ОБРАБОТКА ТЕКСТОВЫХ КОМАНД И ВВОДА
      when Telegram::Bot::Types::Message
        next unless update.text # Пропускаем стикеры/фото
        
        chat_id = update.chat.id
        text = update.text

        case text
        when "/start"
          # Очищаем состояние при старте и показываем главные кнопки
          States.clear(chat_id)
          bot.api.send_message(
            chat_id: chat_id, 
            text: "Привет! Я помогу тебе проанализировать вакансии на портале ТрудВсем.\nНажми кнопку ниже, чтобы начать.",
            reply_markup: UiHelpers.main_keyboard,
            parse_mode: 'HTML'
          )

        when "🔍 Начать поиск"
          States.set(chat_id, States::AWAITING_KEYWORD)
          bot.api.send_message(chat_id: chat_id, text: "Введите название профессии (например, <i>Python developer</i>):", parse_mode: 'HTML')

        when "❓ Помощь"
          bot.api.send_message(chat_id: chat_id, text: UiHelpers.help_text, parse_mode: 'HTML')

        else
          # Логика обработки ввода профессии
          if States.get(chat_id) == States::AWAITING_KEYWORD
            bot.api.send_message(chat_id: chat_id, text: "🔎 Ищу вакансии по запросу <b>'#{text}'</b>. Пожалуйста, подождите...", parse_mode: 'HTML')
            
            # Вызов аналитики из гема
            result = JobMarketAnalytics.analyze_and_report(text)
            
            if result[:error]
              bot.api.send_message(chat_id: chat_id, text: "❌ Ошибка: #{result[:error]}", parse_mode: 'HTML')
              States.set(chat_id, States::IDLE)
            else
              # Сохраняем результат в States (с проверкой на nil через timestamp внутри)
              States.save_data(chat_id, text, result)
              States.set(chat_id, States::IDLE)

              # Отправляем краткое превью и Инлайн-кнопки
              teaser = UiHelpers.short_teaser(
                result[:vacancies_count],
                result[:average_salary],
                result[:median_salary],
                result[:top_skills]
              )
              bot.api.send_message(
                chat_id: chat_id, 
                text: teaser, 
                reply_markup: UiHelpers.inline_menu, 
                parse_mode: 'HTML'
              )
            end
          else
            bot.api.send_message(chat_id: chat_id, text: "Воспользуйтесь меню или напишите /start")
          end
        end

      # 2. ОБРАБОТКА НАЖАТИЙ НА ИНЛАЙН-КНОПКИ (CallbackQuery)
      when Telegram::Bot::Types::CallbackQuery
        chat_id = update.message.chat.id
        
        # Проверка на nil (Очистка данных через 30 мин в states.rb)
        user_session = States.get_data(chat_id) 
        
        if user_session.nil?
          bot.api.send_message(
            chat_id: chat_id, 
            text: "⚠️ Данные сессии истекли или были очищены. Пожалуйста, начните новый поиск.",
            parse_mode: 'HTML'
          )
          next
        end

        keyword = user_session[:keyword]
        data = user_session[:data]

        case update.data
        when 'full_stats'
          report = UiHelpers.detailed_report(keyword, data)
          bot.api.send_message(chat_id: chat_id, text: report, parse_mode: 'HTML')
          
        when 'top_skills'
          text = "<b>🚀 Полный анализ навыков для #{keyword}:</b>\n\n"
          # Используем форматирование с <code> внутри хелпера
          text += UiHelpers.format_top_skills(data[:top_skills], 15, data[:vacancies_count])
          bot.api.send_message(chat_id: chat_id, text: text, parse_mode: 'HTML')

        when 'html_report'
          bot.api.send_message(chat_id: chat_id, text: "Подготавливаю файл отчета...")
          bot.api.send_document(
            chat_id: chat_id, 
            document: Faraday::UploadIO.new(data[:report_path], 'text/html')
          )

        when 'new_search'
          States.set(chat_id, States::AWAITING_KEYWORD)
          bot.api.send_message(chat_id: chat_id, text: "Введите название новой профессии:")
        end
      end

    rescue StandardError => e
      puts "‼️ Ошибка: #{e.message}"
      puts e.backtrace.first(5)
    end
  end
end