-- ============================================================
-- 搜索替换：grug-far
--   在整个项目里搜索并替换，替换前有实时预览，可逐个确认或一次性完成
--
--   空格 f r  项目内搜索替换（也在 空格 f 菜单里）
--   空格 f W  替换光标下的单词（自动填入搜索词）
--
-- 进入替换窗口后：
--   填好搜索内容和替换内容，界面上会实时预览 diff
--   空格 r  执行替换（写入文件）      空格 c  关闭窗口
--   空格 j / 空格 k  逐个应用 / 撤销下一条匹配
--   空格 s  把手动改过的结果行同步回文件（一般用不到）
-- ============================================================
return {
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    keys = {
      {
        "<leader>fr",
        function()
          require("grug-far").open()
        end,
        desc = "项目内搜索替换",
      },
      {
        "<leader>fW",
        function()
          require("grug-far").open({
            prefills = {
              search = vim.fn.expand("<cword>"),
              -- 按字面匹配，单词里含正则符号（如括号）也不会出错
              flags = "--fixed-strings",
            },
          })
        end,
        desc = "替换光标下的单词",
      },
    },
    opts = {},
  },
}
