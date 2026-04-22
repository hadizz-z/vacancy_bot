module UiHelpers
  # Рисует полоску прогресса
  def self.draw_bar(percent, width = 15)
    filled = ((percent / 100.0) * width).round
    "█" * filled + "░" * (width - filled)
  end

  # Кнопки главного меню (внизу экрана)
  def self.main_keyboard
    # Имя переменной изменено с Kb на kb (строчная буква), чтобы избежать ошибки
    kb = [
      [Telegram::Bot::Types::KeyboardButton.new(text: "🔍 Начать поиск")],
      [Telegram::Bot::Types::KeyboardButton.new(text: "❓ Помощь")]
    ]
    Telegram::Bot::Types::ReplyKeyboardMarkup.new(keyboard: kb, resize_keyboard: true)
  end

  # Кнопки действий (под сообщением)
  def self.inline_menu
    buttons = [
      [Telegram::Bot::Types::InlineKeyboardButton.new(text: "📊 Подробная статистика", callback_data: 'full_stats')],
      [Telegram::Bot::Types::InlineKeyboardButton.new(text: "🚀 Топ навыков", callback_data: 'top_skills')],
      [Telegram::Bot::Types::InlineKeyboardButton.new(text: "📄 HTML отчет", callback_data: 'html_report')],
      [Telegram::Bot::Types::InlineKeyboardButton.new(text: "🔄 Новый поиск", callback_data: 'new_search')]
    ]
    Telegram::Bot::Types::InlineKeyboardMarkup.new(inline_keyboard: buttons)
  end

  # Форматирование подробной статистики
  def self.detailed_report(keyword, data)
    res = "<b>ПОДРОБНАЯ СТАТИСТИКА | #{keyword}</b>\n"
    res += "━━━━━━━━━━━━━━━━━━━━━━━━\n\n"
    res += "📌 <b>ОБЩАЯ ИНФОРМАЦИЯ</b>\n"
    res += "• Всего вакансий: #{data[:vacancies_count]}\n"
    res += "• Средняя ЗП: #{data[:average_salary]} ₽\n"
    res += "• Медианная ЗП: #{data[:median_salary]} ₽\n\n"
    res += "🏢 <b>ТОП РАБОТОДАТЕЛЕЙ</b>\n"
    
    if data[:top_employers] && !data[:top_employers].empty?
      data[:top_employers].each_with_index do |(name, count), i|
        res += "#{i+1}. #{name} — #{count}\n"
      end
    else
      res += "Нет данных по работодателям\n"
    end
    
    res += "\n━━━━━━━━━━━━━━━━━━━━━━━━"
    res
  end

  def self.help_text
    "<b>🤖 Справка по боту</b>\n\n" \
    "Я помогу тебе проанализировать рынок труда России.\n" \
    "1. Нажми <b>Начать поиск</b>\n" \
    "2. Введи профессию (например: <i>Ruby Developer</i>)\n" \
    "3. Получи отчет и изучи навыки!"
  end

  def self.format_top_skills(skills_hash, limit = 10, total_vacancies)
    return "Нет данных" if skills_hash.nil? || skills_hash.empty?

    skills_hash.first(limit).map do |skill, count|
      percent = (count.to_f / total_vacancies * 100).round
      bar = draw_bar(percent)
      # Используем <code> для моноширинности и выравнивания
      "<code>#{skill.ljust(15)}</code> #{bar} #{count} (#{percent}%)"
    end.join("\n")
  end

  # Добавим заглушку для teaser, если она вызывается в bot.rb
  def self.short_teaser(count, avg, median, skills)
    "<b>Найдено вакансий:</b> #{count}\n" \
    "<b>Средняя ЗП:</b> #{avg} ₽\n" \
    "<b>Медиана:</b> #{median} ₽\n\n" \
    "Используй кнопки ниже для деталей 👇"
  end
end